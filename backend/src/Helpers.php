<?php
declare(strict_types=1);

namespace AhlouSuna;

final class Helpers
{
    public static function sendCorsHeaders(): void
    {
        $origin = $_SERVER['HTTP_ORIGIN'] ?? '*';
        header('Access-Control-Allow-Origin: ' . ($origin !== '' ? $origin : '*'));
        header('Access-Control-Allow-Credentials: true');
        header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
        header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With');
        header('Access-Control-Expose-Headers: Content-Disposition');

        if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
            http_response_code(204);
            exit;
        }
    }

    public static function json(mixed $data, int $status = 200): never
    {
        http_response_code($status);
        header('Content-Type: application/json; charset=utf-8');
        echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        exit;
    }

    public static function error(string $message, int $status = 400, array $details = []): never
    {
        $payload = ['ok' => false, 'error' => $message];
        if (!empty($details)) {
            $payload['details'] = $details;
        }
        self::json($payload, $status);
    }

    public static function ok(mixed $data = null, string $message = '', int $status = 200): never
    {
        $payload = ['ok' => true];
        if ($message !== '') {
            $payload['message'] = $message;
        }
        if ($data !== null) {
            $payload['data'] = $data;
        }
        self::json($payload, $status);
    }

    public static function getJsonBody(): array
    {
        $raw = file_get_contents('php://input');
        if ($raw === false || trim($raw) === '') {
            return $_POST;
        }
        $decoded = json_decode($raw, true);
        return is_array($decoded) ? $decoded : $_POST;
    }

    public static function normalizeModePaiement(?string $mode): string
    {
        $m = strtolower(trim((string) $mode));
        $m = str_replace(['è', 'é', 'ê', ' ', '-'], ['e', 'e', 'e', '_', '_'], $m);
        return match ($m) {
            'especes', 'espece', 'cash' => 'especes',
            'wave' => 'wave',
            'orange_money', 'orange_m', 'orange_m.', 'om', 'orange' => 'orange_money',
            default => '',
        };
    }

    public static function modePaiementLabel(?string $mode): string
    {
        return match ($mode) {
            'especes' => 'Espèces',
            'wave' => 'Wave',
            'orange_money' => 'Orange Money',
            default => 'Non précisé',
        };
    }

    public static function formatFcfa(int|float|string|null $amount): string
    {
        $n = (int) round((float) ($amount ?? 0));
        return number_format($n, 0, ',', ' ');
    }

    public static function formatDateFr(?string $isoDate, bool $withYear = true): string
    {
        if (!$isoDate) {
            return '';
        }
        $ts = strtotime($isoDate);
        if ($ts === false) {
            return $isoDate;
        }
        return date($withYear ? 'd/m/Y' : 'd/m', $ts);
    }

    public static function formatDateTimeFr(?string $isoDateTime): string
    {
        if (!$isoDateTime) {
            return '';
        }
        $ts = strtotime($isoDateTime);
        if ($ts === false) {
            return $isoDateTime;
        }
        return date('d/m/Y à H:i', $ts);
    }

    public static function cleanDate(?string $input, bool $defaultToday = true): string
    {
        $v = trim((string) $input);
        if ($v === '') {
            return $defaultToday ? date('Y-m-d') : '';
        }
        // Accept dd/mm/yyyy
        if (preg_match('/^(\d{2})\/(\d{2})\/(\d{4})$/', $v, $m)) {
            return sprintf('%s-%s-%s', $m[3], $m[2], $m[1]);
        }
        // Accept yyyy-mm-dd
        if (preg_match('/^(\d{4}-\d{2}-\d{2})/', $v, $m)) {
            return $m[1];
        }
        $ts = strtotime($v);
        if ($ts !== false) {
            return date('Y-m-d', $ts);
        }
        return $defaultToday ? date('Y-m-d') : '';
    }

    public static function cleanInt(mixed $value): int
    {
        if (is_int($value)) {
            return $value;
        }
        $str = preg_replace('/[^\d\-]/', '', (string) $value);
        return (int) $str;
    }

    public static function escapeHtml(?string $value): string
    {
        return htmlspecialchars((string) $value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
    }

    public static function normalizePhoneForWhatsApp(?string $phone): string
    {
        $digits = preg_replace('/\D+/', '', (string) $phone);
        if ($digits === '') {
            return '';
        }
        if (str_starts_with($digits, '00')) {
            $digits = substr($digits, 2);
        }
        // Numéro sénégalais à 9 chiffres (77, 78, 76, 70, 75...)
        if (strlen($digits) === 9 && str_starts_with($digits, '7')) {
            return '221' . $digits;
        }
        return $digits;
    }
}
