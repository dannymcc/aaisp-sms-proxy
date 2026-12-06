<?php

function find_push_registration(PDO $db, string $account): ?array
{
    // AAISP uses +country-code numbers; Groundwire may omit the leading +.
    // Keep existing registrations usable and prefer the latest if both forms exist.
    $stmt = $db->prepare("SELECT * FROM push_tokens WHERE ltrim(account, '+') = ltrim(?, '+') ORDER BY updated_at DESC LIMIT 1");
    $stmt->execute([$account]);
    $registration = $stmt->fetch(PDO::FETCH_ASSOC);

    return $registration === false ? null : $registration;
}
