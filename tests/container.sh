#!/bin/sh
set -eu

engine=${CONTAINER_ENGINE:-docker}
image=${1:-aaisp-sms-proxy:test}
name=aaisp-sms-proxy-test-$$
volume=$name-data
cleanup() {
    "$engine" rm -f "$name" >/dev/null 2>&1 || :
    "$engine" volume rm "$volume" >/dev/null 2>&1 || :
}
trap cleanup EXIT HUP INT TERM

"$engine" image inspect --format '{{json .Config.Healthcheck}}' "$image" | grep 'health.php' >/dev/null
echo 'PASS: image includes HTTP health check'

# CLI commands must still work when overriding the default Apache command.
"$engine" run --rm --network none "$image" php -r 'echo "PASS: CLI override\n";'
"$engine" volume create "$volume" >/dev/null
start() {
    "$engine" run -d --name "$name" --network none -v "$volume:/var/www/data" "$image" >/dev/null
    attempt=0
    until "$engine" exec "$name" php -r '$body = @file_get_contents("http://127.0.0.1/health.php?token=container-test-secret"); $health = json_decode($body ?: "", true); exit(($health["status"] ?? "") === "ok" ? 0 : 1);'; do
        attempt=$((attempt + 1))
        if [ "$attempt" -ge 30 ]; then
            "$engine" logs "$name"
            exit 1
        fi
        sleep 1
    done
}
start
echo 'PASS: packaged application serves healthy HTTP response'

"$engine" exec "$name" php -r '
foreach (["index", "receive", "fetch", "push_register", "heartbeat", "status", "prune", "health"] as $name) {
    if (!is_file("/var/www/html/$name.php")) { exit(1); }
}
$db = new PDO("sqlite:/var/www/data/messages.db");
$db->exec("CREATE TABLE container_test (value TEXT)");
$insert = $db->prepare("INSERT INTO container_test VALUES (?)");
$insert->execute(["persisted"]);
'
echo 'PASS: image includes all application endpoints'

# The HTTP request must be logged, but its credential-like query must not be.
logs=$("$engine" logs "$name" 2>&1)
printf '%s\n' "$logs" | grep 'GET /health.php HTTP/' >/dev/null
if printf '%s\n' "$logs" | grep 'container-test-secret' >/dev/null; then
    echo 'FAIL: query string leaked into access logs' >&2
    exit 1
fi
echo 'PASS: access log omits query string'

"$engine" rm -f "$name" >/dev/null
start
"$engine" exec "$name" php -r '$db = new PDO("sqlite:/var/www/data/messages.db"); exit($db->query("SELECT value FROM container_test")->fetchColumn() === "persisted" ? 0 : 1);'
echo 'PASS: database survives container recreation'
