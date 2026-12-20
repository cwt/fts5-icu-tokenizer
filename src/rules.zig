const std = @import("std");

pub const ICU_RULE_BASE = "NFKD; ";
pub const ICU_RULE_LATIN_NORMALIZE = "Latin-ASCII; Lower; ";
// Bug #34: TH and KO share the identical chain; one definition, two names.
const ICU_RULE_SIMPLE_LOWER = ICU_RULE_BASE ++ "Lower; NFKC";
pub const ICU_RULE_JA = ICU_RULE_BASE ++ "Hiragana-Katakana; Lower; NFKC";
pub const ICU_RULE_ZH = ICU_RULE_BASE ++ "Traditional-Simplified; Lower; NFKC";
pub const ICU_RULE_TH = ICU_RULE_SIMPLE_LOWER;
pub const ICU_RULE_KO = ICU_RULE_SIMPLE_LOWER;
pub const ICU_RULE_AR = ICU_RULE_BASE ++ "Arabic-Latin; " ++ ICU_RULE_LATIN_NORMALIZE ++ "NFKC";
pub const ICU_RULE_RU = ICU_RULE_BASE ++ "Russian-Latin/BGN; " ++ ICU_RULE_LATIN_NORMALIZE ++ "NFKC";
pub const ICU_RULE_HE = ICU_RULE_BASE ++ "Hebrew-Latin; " ++ ICU_RULE_LATIN_NORMALIZE ++ "NFKC";
pub const ICU_RULE_EL = ICU_RULE_BASE ++ "Greek-Latin; " ++ ICU_RULE_LATIN_NORMALIZE ++ "NFKC";
// Bug #28: conversions run before the final Lower; NFKC, mirroring
// ICU_RULE_JA / ICU_RULE_ZH. The old order normalized first and converted
// last, so conversion output never saw Lower/NFKC and the universal chain
// disagreed with the locale chains on the same text.
pub const ICU_RULE_DEFAULT = ICU_RULE_BASE ++ "Arabic-Latin; Russian-Latin/BGN; Hebrew-Latin; " ++
    "Greek-Latin; Latin-ASCII; Traditional-Simplified; " ++
    "Hiragana-Katakana; Lower; NFKC";

pub const RuleFeatures = struct {
    uses_russian_bgn: bool,
    uses_ar_he_latin: bool,
};

// Bug #42: single function for sniffing rule string features (Russian-Latin/BGN
// and Arabic/Hebrew Latinization). Shared by infoFor and transliterateString.
pub fn sniffRuleFeatures(rule_set: []const u8) RuleFeatures {
    return .{
        .uses_russian_bgn = std.mem.indexOf(u8, rule_set, "Russian-Latin/BGN") != null,
        .uses_ar_he_latin = std.mem.indexOf(u8, rule_set, "Arabic-Latin") != null or
            std.mem.indexOf(u8, rule_set, "Hebrew-Latin") != null,
    };
}

pub const LocaleInfo = struct {
    rules: []const u8,
    tokenizer_name: []const u8,
    // Bug #34: rule features sniffed once here instead of rescanning rule
    // text at every use site in tokenizer.zig.
    uses_russian_bgn: bool,
    uses_ar_he_latin: bool,
};

fn infoFor(rule_set: []const u8, name: []const u8) LocaleInfo {
    const feat = sniffRuleFeatures(rule_set);
    return .{
        .rules = rule_set,
        .tokenizer_name = name,
        .uses_russian_bgn = feat.uses_russian_bgn,
        .uses_ar_he_latin = feat.uses_ar_he_latin,
    };
}

// Case-insensitive equality for a language subtag.
fn langEql(a: []const u8, b: []const u8) bool {
    return a.len == b.len and std.ascii.eqlIgnoreCase(a, b);
}

// Bug #42/#48: single canonical alias table shared by rules.getLocaleInfo and
// tokenizer.isValidLocaleLanguage. Each entry maps one language code/alias to
// its rule set and tokenizer name.
pub const LocaleAlias = struct {
    code: []const u8,
    rules: []const u8,
    tokenizer_name: []const u8,
};

pub const supported_aliases = [_]LocaleAlias{
    .{ .code = "ja", .rules = ICU_RULE_JA, .tokenizer_name = "icu_ja" },
    .{ .code = "jp", .rules = ICU_RULE_JA, .tokenizer_name = "icu_ja" },
    .{ .code = "zh", .rules = ICU_RULE_ZH, .tokenizer_name = "icu_zh" },
    .{ .code = "cn", .rules = ICU_RULE_ZH, .tokenizer_name = "icu_zh" },
    .{ .code = "th", .rules = ICU_RULE_TH, .tokenizer_name = "icu_th" },
    .{ .code = "ko", .rules = ICU_RULE_KO, .tokenizer_name = "icu_ko" },
    .{ .code = "kr", .rules = ICU_RULE_KO, .tokenizer_name = "icu_ko" },
    .{ .code = "ar", .rules = ICU_RULE_AR, .tokenizer_name = "icu_ar" },
    .{ .code = "ru", .rules = ICU_RULE_RU, .tokenizer_name = "icu_ru" },
    .{ .code = "he", .rules = ICU_RULE_HE, .tokenizer_name = "icu_he" },
    .{ .code = "iw", .rules = ICU_RULE_HE, .tokenizer_name = "icu_he" },
    .{ .code = "el", .rules = ICU_RULE_EL, .tokenizer_name = "icu_el" },
    .{ .code = "gr", .rules = ICU_RULE_EL, .tokenizer_name = "icu_el" },
};

pub fn isSupportedLanguageAlias(lang: []const u8) bool {
    for (supported_aliases) |entry| {
        if (langEql(lang, entry.code)) return true;
    }
    return false;
}

pub fn getLocaleInfo(locale: []const u8) LocaleInfo {
    if (locale.len >= 2) {
        // Bug #21: match the FULL language subtag (up to '-', '_' or '@')
        // case-insensitively. The previous raw two-byte prefix compare was
        // case-sensitive ("JA_JP" fell through to DEFAULT while ICU itself
        // accepts that spelling) and unanchored ("kok"/Konkani matched ko,
        // "arn"/Mapudungun matched ar, "jam"/Jamaican Creole matched ja).
        const lang = locale[0 .. std.mem.indexOfAny(u8, locale, "-_@") orelse locale.len];
        for (supported_aliases) |entry| {
            if (langEql(lang, entry.code)) return infoFor(entry.rules, entry.tokenizer_name);
        }
    }
    return infoFor(ICU_RULE_DEFAULT, "icu");
}

pub fn getRulesForLocale(locale: []const u8) []const u8 {
    return getLocaleInfo(locale).rules;
}

pub fn getTokenizerNameForLocale(locale: []const u8) []const u8 {
    return getLocaleInfo(locale).tokenizer_name;
}

test "rules mapping" {
    try std.testing.expectEqualStrings(ICU_RULE_JA, getRulesForLocale("ja"));
    try std.testing.expectEqualStrings(ICU_RULE_ZH, getRulesForLocale("zh-CN"));
    try std.testing.expectEqualStrings(ICU_RULE_DEFAULT, getRulesForLocale("en_US"));

    const info_ja = getLocaleInfo("ja_JP");
    try std.testing.expectEqualStrings(ICU_RULE_JA, info_ja.rules);
    try std.testing.expectEqualStrings("icu_ja", info_ja.tokenizer_name);
}

// Bug #28: the universal chain must convert (Traditional-Simplified,
// Hiragana-Katakana) before the final Lower; NFKC, exactly like the JA/ZH
// chains — never normalize first and convert last.
test "default chain converts before it normalizes (bug #28)" {
    const i_trad = std.mem.indexOf(u8, ICU_RULE_DEFAULT, "Traditional-Simplified");
    const i_hk = std.mem.indexOf(u8, ICU_RULE_DEFAULT, "Hiragana-Katakana");
    const i_lower = std.mem.indexOf(u8, ICU_RULE_DEFAULT, "Lower");
    const i_nfkc = std.mem.lastIndexOf(u8, ICU_RULE_DEFAULT, "NFKC");
    try std.testing.expect(i_trad != null and i_hk != null and i_lower != null and i_nfkc != null);
    try std.testing.expect(i_trad.? < i_lower.?);
    try std.testing.expect(i_hk.? < i_lower.?);
    try std.testing.expect(i_lower.? < i_nfkc.?);
    try std.testing.expect(std.mem.endsWith(u8, ICU_RULE_DEFAULT, "NFKC"));
}

// Bug #21: language matching must be case-insensitive (ICU locale IDs are)
// and anchored at the full subtag, so unrelated languages that merely start
// with the same two letters keep the universal rules.
test "rules mapping is case-insensitive and subtag-anchored (bug #21)" {
    // Case-insensitivity matches ICU's own canonicalization…
    try std.testing.expectEqualStrings(ICU_RULE_JA, getRulesForLocale("JA_JP"));
    try std.testing.expectEqualStrings(ICU_RULE_HE, getRulesForLocale("IW"));
    try std.testing.expectEqualStrings(ICU_RULE_EL, getRulesForLocale("Gr"));
    try std.testing.expectEqualStrings("icu_ja", getTokenizerNameForLocale("Ja"));

    // …while unanchored prefixes must not hijack unrelated languages.
    try std.testing.expectEqualStrings(ICU_RULE_DEFAULT, getRulesForLocale("kok")); // Konkani, not ko
    try std.testing.expectEqualStrings(ICU_RULE_DEFAULT, getRulesForLocale("arn")); // Mapudungun, not ar
    try std.testing.expectEqualStrings(ICU_RULE_DEFAULT, getRulesForLocale("jam")); // Jamaican Creole, not ja
    try std.testing.expectEqualStrings("icu", getTokenizerNameForLocale("kok"));
}

// Bug #34: feature flags are computed once per locale lookup; this test
// pins them so a future rule edit that drops a leg fails loudly here.
test "locale info precomputes rule feature flags (bug #34)" {
    const ru = getLocaleInfo("ru");
    try std.testing.expect(ru.uses_russian_bgn);
    try std.testing.expect(!ru.uses_ar_he_latin);

    const ar = getLocaleInfo("ar");
    try std.testing.expect(ar.uses_ar_he_latin);
    try std.testing.expect(!ar.uses_russian_bgn);

    const he = getLocaleInfo("he");
    try std.testing.expect(he.uses_ar_he_latin);

    const ja = getLocaleInfo("ja");
    try std.testing.expect(!ja.uses_russian_bgn and !ja.uses_ar_he_latin);

    const uni = getLocaleInfo("");
    try std.testing.expect(uni.uses_russian_bgn and uni.uses_ar_he_latin);
}

// Bug #14: Cyrillic-Latin (any variant, and the diacritic-strip post-filter)
// collapses щ/ш/с -> s and ж/з -> z. Russian-Latin/BGN keeps them distinct
// (борщ->borshch, шар->shar, жар->zhar) and is pure ASCII. Available as
// Russian-Latin/BGN on ICU 67 and later (plain Russian-Latin does not exist).
test "rules use Russian-Latin/BGN for Russian (bug #14)" {
    try std.testing.expect(std.mem.indexOf(u8, ICU_RULE_RU, "Russian-Latin/BGN") != null);
    try std.testing.expect(std.mem.indexOf(u8, ICU_RULE_DEFAULT, "Russian-Latin/BGN") != null);
    try std.testing.expect(std.mem.indexOf(u8, ICU_RULE_RU, "Cyrillic-Latin") == null);
    try std.testing.expect(std.mem.indexOf(u8, ICU_RULE_DEFAULT, "Cyrillic-Latin") == null);
}

// Bug #42: tests for factored sniffRuleFeatures and isSupportedLanguageAlias helpers.
test "sniffRuleFeatures detects Russian BGN and Arabic/Hebrew Latinization (bug #42)" {
    const f_ru = sniffRuleFeatures(ICU_RULE_RU);
    try std.testing.expect(f_ru.uses_russian_bgn);
    try std.testing.expect(!f_ru.uses_ar_he_latin);

    const f_ar = sniffRuleFeatures(ICU_RULE_AR);
    try std.testing.expect(f_ar.uses_ar_he_latin);
    try std.testing.expect(!f_ar.uses_russian_bgn);

    const f_he = sniffRuleFeatures(ICU_RULE_HE);
    try std.testing.expect(f_he.uses_ar_he_latin);
    try std.testing.expect(!f_he.uses_russian_bgn);

    const f_ja = sniffRuleFeatures(ICU_RULE_JA);
    try std.testing.expect(!f_ja.uses_russian_bgn);
    try std.testing.expect(!f_ja.uses_ar_he_latin);

    const f_uni = sniffRuleFeatures(ICU_RULE_DEFAULT);
    try std.testing.expect(f_uni.uses_russian_bgn);
    try std.testing.expect(f_uni.uses_ar_he_latin);
}

test "isSupportedLanguageAlias recognizes all 13 aliases case-insensitively (bug #42)" {
    for (supported_aliases) |entry| {
        try std.testing.expect(isSupportedLanguageAlias(entry.code));
    }
    try std.testing.expect(isSupportedLanguageAlias("JA"));
    try std.testing.expect(isSupportedLanguageAlias("Ru"));
    try std.testing.expect(isSupportedLanguageAlias("ZH"));

    try std.testing.expect(!isSupportedLanguageAlias("en"));
    try std.testing.expect(!isSupportedLanguageAlias("fr"));
    try std.testing.expect(!isSupportedLanguageAlias("de"));
    try std.testing.expect(!isSupportedLanguageAlias(""));
}

// Bug #48: every supported alias must map through the same table to its
// non-default rule set and tokenizer name, case-insensitively.
test "every supported alias maps to its intended rules and tokenizer name (bug #48)" {
    for (supported_aliases) |entry| {
        const info = getLocaleInfo(entry.code);
        try std.testing.expectEqualStrings(entry.rules, info.rules);
        try std.testing.expectEqualStrings(entry.tokenizer_name, info.tokenizer_name);
        try std.testing.expect(!std.mem.eql(u8, entry.rules, ICU_RULE_DEFAULT));
        try std.testing.expect(!std.mem.eql(u8, entry.tokenizer_name, "icu"));

        var upper: [2]u8 = .{ std.ascii.toUpper(entry.code[0]), std.ascii.toUpper(entry.code[1]) };
        const upper_info = getLocaleInfo(&upper);
        try std.testing.expectEqualStrings(entry.rules, upper_info.rules);
        try std.testing.expectEqualStrings(entry.tokenizer_name, upper_info.tokenizer_name);
    }
}
