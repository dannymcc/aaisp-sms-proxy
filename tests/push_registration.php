<?php
require_once __DIR__ . '/../config/push_helpers.php';

$db = new PDO('sqlite::memory:');
$db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
$db->exec('CREATE TABLE push_tokens (account TEXT PRIMARY KEY, updated_at TEXT, push_token TEXT)');
$insert = $db->prepare('INSERT INTO push_tokens VALUES (?, ?, ?)');

$cases = [
    ['existing digits-only registration', [['441234567890', '2026-01-01T00:00:00+00:00', 'digits']], '+441234567890', 'digits'],
    ['existing plus registration', [['+441234567890', '2026-01-01T00:00:00+00:00', 'plus']], '+441234567890', 'plus'],
    ['recipient without plus', [['+441234567890', '2026-01-01T00:00:00+00:00', 'plus']], '441234567890', 'plus'],
    ['newer plus registration', [
        ['441234567890', '2026-01-01T00:00:00+00:00', 'old'],
        ['+441234567890', '2026-01-02T00:00:00+00:00', 'new'],
    ], '+441234567890', 'new'],
    ['newer digits registration', [
        ['+441234567890', '2026-01-01T00:00:00+00:00', 'old'],
        ['441234567890', '2026-01-02T00:00:00+00:00', 'new'],
    ], '+441234567890', 'new'],
    ['different recipient', [['441234567891', '2026-01-01T00:00:00+00:00', 'unrelated']], '+441234567890', null],
    ['no registrations', [], '+441234567890', null],
    ['parameter remains literal', [['441234567890', '2026-01-01T00:00:00+00:00', 'unrelated']], "' OR 1=1 --", null],
];

foreach ($cases as [$name, $rows, $account, $expected]) {
    $db->exec('DELETE FROM push_tokens');
    foreach ($rows as $row) {
        $insert->execute($row);
    }
    $result = find_push_registration($db, $account);
    if (($result['push_token'] ?? null) !== $expected) {
        throw new RuntimeException('FAIL: ' . $name);
    }
    echo 'PASS: ' . $name . PHP_EOL;
}
