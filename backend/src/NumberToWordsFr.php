<?php
declare(strict_types=1);

namespace AhlouSuna;

final class NumberToWordsFr
{
    private const UNITS = [
        0 => 'zéro', 1 => 'un', 2 => 'deux', 3 => 'trois', 4 => 'quatre',
        5 => 'cinq', 6 => 'six', 7 => 'sept', 8 => 'huit', 9 => 'neuf',
        10 => 'dix', 11 => 'onze', 12 => 'douze', 13 => 'treize', 14 => 'quatorze',
        15 => 'quinze', 16 => 'seize',
    ];

    private const TENS = [
        20 => 'vingt', 30 => 'trente', 40 => 'quarante', 50 => 'cinquante',
        60 => 'soixante', 70 => 'soixante', 80 => 'quatre-vingt', 90 => 'quatre-vingt',
    ];

    public static function toWords(int $number): string
    {
        if ($number < 0) {
            return 'moins ' . self::toWords(-$number);
        }
        if ($number === 0) {
            return 'zéro';
        }
        return trim(preg_replace('/\s+/', ' ', self::convertChunk($number)));
    }

    public static function toFcfaWords(int $amount): string
    {
        $words = self::toWords($amount);
        $unit = abs($amount) <= 1 ? 'franc CFA' : 'francs CFA';
        return $words . ' ' . $unit;
    }

    private static function convertChunk(int $n): string
    {
        if ($n < 17) {
            return self::UNITS[$n];
        }
        if ($n < 20) {
            return 'dix-' . self::UNITS[$n - 10];
        }
        if ($n < 70) {
            $ten = intdiv($n, 10) * 10;
            $rem = $n % 10;
            if ($rem === 0) {
                return self::TENS[$ten];
            }
            if ($rem === 1) {
                return self::TENS[$ten] . ' et un';
            }
            return self::TENS[$ten] . '-' . self::UNITS[$rem];
        }
        if ($n < 80) {
            $rem = $n - 60;
            if ($rem === 11) {
                return 'soixante et onze';
            }
            return 'soixante-' . self::convertChunk($rem);
        }
        if ($n < 100) {
            $rem = $n - 80;
            if ($rem === 0) {
                return 'quatre-vingts';
            }
            return 'quatre-vingt-' . self::convertChunk($rem);
        }
        if ($n < 1000) {
            $hundreds = intdiv($n, 100);
            $rem = $n % 100;
            $prefix = $hundreds === 1 ? 'cent' : self::UNITS[$hundreds] . ' cent';
            if ($rem === 0) {
                return $hundreds > 1 ? $prefix . 's' : $prefix;
            }
            return $prefix . ' ' . self::convertChunk($rem);
        }
        if ($n < 1_000_000) {
            $thousands = intdiv($n, 1000);
            $rem = $n % 1000;
            $prefix = $thousands === 1 ? 'mille' : self::convertChunk($thousands) . ' mille';
            // Retirer le 's' éventuel de cents / quatre-vingts devant mille
            $prefix = preg_replace('/(cent|quatre-vingt)s mille$/', '$1 mille', $prefix);
            return $rem === 0 ? $prefix : $prefix . ' ' . self::convertChunk($rem);
        }
        if ($n < 1_000_000_000) {
            $millions = intdiv($n, 1_000_000);
            $rem = $n % 1_000_000;
            $word = $millions === 1 ? 'million' : 'millions';
            $prefix = self::convertChunk($millions) . ' ' . $word;
            return $rem === 0 ? $prefix : $prefix . ' ' . self::convertChunk($rem);
        }
        $billions = intdiv($n, 1_000_000_000);
        $rem = $n % 1_000_000_000;
        $word = $billions === 1 ? 'milliard' : 'milliards';
        $prefix = self::convertChunk($billions) . ' ' . $word;
        return $rem === 0 ? $prefix : $prefix . ' ' . self::convertChunk($rem);
    }
}
