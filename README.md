# Navilo

**Find what fits you.**

Navilo is a Flutter mobile app project for discovering and evaluating food, cosmetics, and personal care products against transparent ingredient rules and personal preferences.

## Status

Development prototype. The main flow now separates product capture, ingredient-text review and results. Barcode scanning, camera/gallery capture, cropping and on-device OCR are implemented but must still be validated on a physical Android device; static analysis is not a device test.

## Implemented

- Skippable first-use introduction, remembered on this device.
- A focused home screen with barcode scan, camera and gallery actions.
- The barcode screen has a torch button, checks the GTIN check digit of scanned and typed codes, and offers retry or manual entry when camera permission is denied or the camera cannot open.
- A separate review screen with source text, specific reading warnings and explicit completeness confirmation.
- A separate results screen with ingredient chips, distinct gluten/lactose/sugar claim colours and expandable sources/limitations.
- A bundled catalogue of 808 food and 918 cosmetic records (counted from `assets/curated_products.json` and `assets/curated_cosmetics.json`) that works offline and can be browsed and searched. A barcode scanned under the wrong category is still found, and evaluated with the rules of the product's own category.
- Sequential barcode lookup across Open Food Facts, Open Beauty Facts, Open Products Facts and Open Pet Food Facts. A record is accepted only when the API reports `status: 1` and supplies ingredient text.
- If barcode lookup fails, UPCitemdb can supply a product title and the Open Facts search endpoints can return ingredient-bearing candidates. A candidate is never selected automatically: the user must choose it and compare its barcode and ingredients against the package. Manual product-name search is also available.
- Source, database update date, and an explicit unverified-community-data label are shown with results. Product-name matches are marked and require the same package review before analysis.
- On-device Latin-script OCR with crop/rotate and manual correction of misread text.
- Optional device-local product library with separate Food/Cosmetics sections, name/barcode search, full ingredient details and five recently saved products on home. Products can be named and saved without a barcode. Existing barcode records remain readable.
- Optional text-only community contributions use Supabase: after OCR review, the user can explicitly consent to send the barcode, product name and reviewed ingredient text to a private moderation queue. Only approved records are returned to other users; personal photos and preferences are never included.
- Persistent language, self-reported skin type and dietary preferences. Food results include a "For your preferences" section (`lib/domain/preference_fit.dart`) that lists conflicts first (gluten, lactose, sugar, refined sugar, vegan), FODMAP cautions and preferences that cannot be judged from ingredients (ketogenic, low-fat). It never states that a product is suitable. The food catalogue marks conflicting products and can hide them. The vegan check uses `assets/vegan.json`, a source-referenced list of common animal-derived names (Vegan Society, Regulation (EC) No 853/2004 via gov.ie, EFSA E 120); no match does not mean vegan. Beeswax (E901) and shellac (E904) count as animal-derived; additives that may be animal-derived (E471 and other fatty-acid emulsifiers, E322 lecithin unless soy or sunflower is named, E920, E966, flavourings under Regulation (EC) No 1334/2008) produce a caution, not a conflict (Deutscher Tierschutzbund E-number list). Food results also list the 14 regulated allergens (`assets/allergens.json`, Turkish Food Codex labelling regulation Annex 1 and FSA Annex II) separately as "contains" and "may contain"; users can mark their own allergies in the profile, which then show as conflicts or cautions. No allergen match does not mean allergen-free. Preferences do not generate recommendations.
- A versioned avoidance dictionary with separate margarine, hydrogenated-oil and trans-fat records and explicit cosmetic ingredient lists.
- A nine-question skin self-assessment with cosmetic fit notes (see below).
- A privacy policy screen, and a "delete all my data on this device" action in the profile. Android backup and device transfer are disabled. See the [privacy policy draft](docs/PRIVACY_POLICY.md).
- Larger touch targets, scalable system text, scrollable layouts, text labels alongside colours and Turkish/English interface copy.

See [Mobile UX flow](docs/MOBILE_UX_FLOW.md) for the screen structure and device acceptance checks.

## Product principles

1. A no-match result says **No ingredient from our list was detected**. The Turkish UI uses **Listemizdeki madde tespit edilmedi**. This is not a safety guarantee.
2. A match means **Does not meet our ingredient policy**, not a medical finding.
3. Personal preferences, scientific evidence, and regulatory status are separate records.
4. Labels cannot rule out lead, cadmium, or arsenic contamination. No heavy-metal-free claim is generated without relevant verified laboratory evidence.
5. FODMAP classifications require serving information and verified data with appropriate usage rights. Ingredient lists alone are insufficient.
   Navilo flags potential FODMAP sources named on the label (fructans, GOS/legumes, fructose sources, lactose, polyols such as sorbitol, mannitol, maltitol, xylitol, isomalt and lactitol) from Monash's label-reading guidance and the ACG low-FODMAP page. A Monash University Low FODMAP Certified or FODMAP Friendly mark on the pack is shown as a label claim that applies to the serving stated on the pack; it is not verified.
6. Gluten-free, vegan, lactose-free, sugar-free, no-added-sugar, and refined-sugar-free are distinct attributes. Missing evidence remains unknown.
   Only sugars and sugar syrups (sugar, glucose, glucose-fructose syrup, honey, agave/maple syrup) are reported as added sugar. Fruit-based sweeteners (apple extract, dates, grape molasses, juice concentrates) and non-sugar sweeteners (stevia, polyols, intense sweeteners) are listed separately as sweeteners, never as added sugar.
7. Health and cycle interests are optional. Navilo does not provide medical advice; its language and functionality must reflect this purpose.

## Continuous integration

`.github/workflows/catalogue-gaps.yml` runs weekly (and on demand): `tool/off_turkey_gaps.py` asks Open Food Facts and Open Beauty Facts for products sold in Turkey that have a barcode and name but no ingredient list, skips anything already in the catalogue, the contribution list or quarantine, and adds them to `assets/contribution_candidates.json` as `off-gap-<barcode>` candidates with ODbL attribution. Ingredients are never guessed and nothing is marked verified; users complete the ingredients from the package in the app's contribution flow, where the barcode is pre-filled. The workflow opens a pull request (enable "Allow GitHub Actions to create and approve pull requests" in repository settings; otherwise it pushes a branch).

`.github/workflows/flutter.yml` runs `flutter analyze` and `flutter test` on every pull request and on pushes to `main`.

## Getting started

Install the Flutter stable SDK and Android tools using the [official guide](https://docs.flutter.dev/install). From the repository root:

```sh
flutter doctor -v
flutter create --platforms=android,ios --project-name navilo --no-overwrite .
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter devices
flutter run -d <device-id>
```

The no-overwrite option preserves existing sources; inspect the Git diff after platform generation. Local iOS builds require macOS and Xcode. Android is the first development target on Windows. The application identifier is `com.melisau.navilo`; release builds need a signing key in `android/key.properties`, see [Android release](docs/ANDROID_RELEASE.md).

### Checks

- Select a clear ingredient-label image with the gallery button or capture it with the camera. Review the extracted text before evaluation. A label containing `Maltitol, Palm Yağı` should match two groups.
- Enter `Margarin` and expect only the margarine rule.
- Cosmetics: enter `Di-HEMA Trimethylhexyl Dicarbamate` and expect Di-HEMA, not HEMA.
- Leave completeness unchecked in the review screen: the result button remains disabled and explains the required confirmation.

## Structure

```text
lib/main.dart             App entry point and shared screen state
lib/home/                 Screens: home, capture, barcode scanner, review, result,
                          catalogue, library, contribution, profile, criteria, privacy
lib/domain/               Rules: ingredient text, policy matching, allergens, dietary
                          analysis, preference fit, nutrition, GTIN, catalogue provenance
lib/data/                 Product lookup, local library, settings, community
                          submission and its session, local data wipe
lib/features/skin_test/   Skin questionnaire, result storage and cosmetic fit
lib/widgets/              Wordmark and ingredient explanations
lib/theme/                Colours and theme
lib/l10n/                 Turkish/English strings
assets/                   Rule dictionaries, bundled catalogues, contribution list
supabase/migrations/      Shared catalogue and moderation schema
tool/                     Catalogue collection, import and validation scripts
test/                     Unit and widget tests
docs/                     Roadmap, setup guides, privacy policy and catalogue audits
```

## Dictionary limitations

The dictionary is a draft based on the founder's avoidance criteria, pending expert review. It does not cover every synonym or entire chemical family. Colorant names and CI codes are independent entries, without unverified equivalences. Detecting fragrance does not establish synthetic origin.

Matching uses whole names anywhere in the text, so nested ingredients in parentheses, functional descriptions ("renklendirici (E120)") and percentages next to names are matched. Before matching, text and aliases are folded (`matchForm` in `lib/domain/policy.dart`): Turkish letters often dropped by OCR (ş, ğ, ü, ö, ç) are folded, and E numbers written as "E 120", "E-120", "E.120" or misread as "E12O" become one token. Other OCR misreads are not guessed. Nutrition tables are read separately from the ingredient text (`lib/domain/nutrition.dart`): rows written as "name value" on one line (`Yağ 31 g`, `of which sugars 12 g`) give per-100 g values; the first column is used, impossible combinations are dropped, and tables that OCR splits into separate name and value columns are not reconstructed. For barcode results, Open Food Facts `nutriments` are used when the label table was not read. The review screen shows the values for confirmation or correction (with an energy consistency check that catches misread digits); only confirmed values decide "low fat" and "sugar-free", and only confirmed values are saved with a library product. "Low fat" and "sugar-free" use the claim limits of Regulation (EC) No 1924/2006 (≤3 g fat/100 g, ≤1.5 g/100 ml; ≤0.5 g sugars); ketogenic only shows the carbohydrate amount. A no-match result does not establish complete label coverage.

## Planned architecture

Flutter → repository layer → product/policy API → PostgreSQL.

Profiles are stored on the device today; account-backed storage may follow as an option. Photo retention will be optional and time-limited. OCR runs on the device; a server fallback has not been chosen. API secrets must remain on the server, with user-level access controls. Any AI explanations will use verified information; evaluation rules and scores will remain deterministic and versioned. A web panel will manage product evidence, dictionary reviews, and policy releases.

## Roadmap

See [the detailed roadmap](docs/ROADMAP.md) for dependencies, acceptance criteria, and estimates. The following work is not finished yet:

1. Flutter setup and first Android device run.
2. Expert dictionary review and more robust label parsing.
3. Camera, barcode and OCR validation on physical devices, lost-image recovery, and stronger ingredient-section extraction.
4. Scoring and product comparisons.
5. Alternatives and administration.
6. Verified, serving-specific FODMAP integration.
7. Reviewed IBS, PCOS, heart-health, menopause, and cycle-interest collections.
8. Recipes, pilot testing, and store releases.

Photo-based skin analysis is a separate future validation project. The first profile will be questionnaire-based.

## References

- [Flutter installation](https://docs.flutter.dev/install)
- [CosIng and its limitations](https://single-market-economy.ec.europa.eu/sectors/cosmetics/cosmetic-ingredient-database_en)
- [Monash FODMAP guidance](https://www.monashfodmap.com/get-app-help/)
- [EFSA: hazard versus risk](https://www.efsa.europa.eu/en/glossary/hazard)
- [KVKK: special categories of personal data](https://www.kvkk.gov.tr/Icerik/2051/Ozel-Nitelikli-Kisisel-Veriler)

Citing a source does not grant permission to copy or commercially reuse its database. Provider licenses must be reviewed before integration.


## Photo scanning status

Camera/gallery and on-device OCR are implemented. Real-image OCR accuracy and native builds are not yet verified. Photograph the ingredients panel closely; full packaging can include unrelated text. Ingredient-heading extraction is heuristic and requires user review. OCR supports Android/iOS only. New native dependencies require a full stop and restart rather than hot reload. iOS requires deployment target 15.5 or newer and must be verified on macOS. Android minSdk is 24. Photos are not uploaded by this implementation.


## Languages and dietary reference data

The in-app EN/TR switch translates interface text and ingredient display names without translating or modifying the original OCR text. Turkish and English aliases resolve to stable rule IDs. The language choice is remembered on the device. Automatic translation and a complete market-wide product catalogue are not implemented.

`assets/dietary.json` contains source-attributed reference entries with bilingual aliases. FSA cereal guidance is reused under OGL v3.0 (Crown copyright; contains public sector information licensed under the Open Government Licence v3.0). Oats receive a separate review flag. The FODMAP seed does not reproduce the Monash app database, portion thresholds or the full ACG table. It only indicates potential sources and never certifies low/high FODMAP status of a scanned product. No-match is unknown. Run `USDA_API_KEY=<key> dart run tool/sync_dietary.dart` periodically to attach USDA FoodData Central FDC IDs to each entry. The command uses an atomic file replacement and leaves the previous data untouched if the request fails. USDA search results are evidence links, not automatic gluten, lactose or FODMAP classifications. Monash data is not copied; only its official reference link may be retained. Confirm commercial reuse terms before expanding third-party content. Original translations and aliases are maintained by Navilo, not endorsed by source organizations.

## October 11 reliability changes

Barcode responses now preserve original ingredient text and expose source date, allergens, trace warnings and claims separately. Empty translated fields fall back to another available language. OCR no longer rewrites ingredients into avoidance-group names, and detecting a heading no longer marks a photo complete. Negation applies to the named occurrence rather than suppressing the entire label. Lactose-free claims no longer suppress wheat references. Android INTERNET permission is included for non-debug builds too. See [Android phone testing](docs/ANDROID_TESTING.md). Taxonomy synchronization and serving-specific FODMAP integration remain planned.


### Barcode data sources (current development configuration)
- Exact barcode lookup checks the personal library, the configured approved Supabase catalogue, the bundled Turkish product catalogue, then Open Food Facts, Open Beauty Facts, Open Products Facts and Open Pet Food Facts. If the selected category has no bundled or shared record, the other category is checked before the online providers.
- USDA demo fallback has been removed; missing ingredients lead to the label photo flow.
- Source names, links and missing-content/service diagnostics remain visible.
- No paid providers or GS1 subscriptions are connected. Automatic manufacturer/licensed feeds are research candidates only. The bundled catalogue contains 808 food and 918 cosmetic records with source links and works without online provider access; source links and check dates are retained. See [bundled catalogue](docs/TURKEY_BUNDLED_CATALOG.md) and the [submitted food lists audit](docs/SUBMITTED_FOOD_LISTS_AUDIT_20261013.md).
- Open Food Facts data reuse must follow its ODbL attribution and applicable share-alike obligations: https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/tutorials/license-be-on-the-legal-side/

### Turkey catalog acquisition

The 2026-10-15 face-cream batch adds 75 retailer-sourced cosmetic records from
Gratis, Watsons, Eve and Rossmann, with GTINs and complete source ingredient
sections. The requested 200-record target remains incomplete (125 remaining).
See the [full list, source links and research limits](docs/catalog_analysis/face_creams_20261015/LISTE.md).
These records ship in the bundled catalogue; this batch has not been uploaded to Supabase.
See [Turkey data sources](docs/TURKEY_DATA_SOURCES.md) for the researched manufacturer/licensed-feed shortlist, unresolved GTIN mappings, pilot criteria, data contract and an unsent outreach draft. These candidates are not live integrations.


### Photo review and offline product recall
Camera/gallery input now opens a crop/rotate editor before on-device OCR. Reviewed ingredient lists can be linked to a barcode and saved on the device; rescanning checks these records before online lookup. Editing clears confirmation, structural OCR warnings block saving, and food/cosmetic records are isolated. See [workflow and phone checks](docs/PHOTO_LOCAL_FLOW.md). Physical camera/OCR accuracy remains to be validated on device.

### Personal product photos
Saved food and cosmetic products support optional gallery photos and camera photos. Thumbnails appear in the library and recent products. Images are copied into private app storage for offline use, preserved when ingredients are updated, and deleted with their product. Photos are not uploaded to the shared catalogue.

Library rows show a larger product photo and name; ingredient details open on tap. Food barcode records can use front images from images.openfoodfacts.org under CC BY-SA 3.0, with source and licence attribution in product details. Personal photos take priority. No arbitrary web image search or automatic public photo upload is performed. Remote images require connectivity.

### Shared catalogue and community contributions
Run Flutter with `--dart-define-from-file=config/supabase.local.json` to enable the Supabase catalogue. Barcode lookup uses personal records first, then exact barcode/category records that a reviewer approved, then Open Facts providers. Lookup does not upload user data. After OCR review and an explicit opt-in, the app can submit the barcode, product name and reviewed ingredient text to a private Supabase moderation queue. The submission is not immediately visible to others; only a trusted reviewer can approve it, following the steps in [Supabase setup](docs/SUPABASE_SETUP.md). Photos and profile/preferences are not shared. See [Supabase setup](docs/SUPABASE_SETUP.md) and [product library](docs/PRODUCT_LIBRARY.md).

Contributions are not automatically written to Open Food Facts. Its official API requires an authenticated contributor account, and updates affect the live community dataset. A future integration should use a separate per-product consent and preview, keep credentials out of the mobile app, preserve source attribution/licensing, and submit only user-reviewed data. Navilo does not scrape retailer websites.

### Brand icon
The selected Navilo identity is a leaf-tipped compass star in deep teal and sage on ivory. Editable master: `assets/brand/navilo-compass.svg`. Android uses vector launcher resources and an adaptive icon. Rebuild and reinstall to refresh the launcher icon; hot reload is not sufficient. iOS launcher assets have not yet been replaced.

### Ingredient-based rice summary
A complete reviewed list consisting entirely of recognized rice/brown rice and salt names receives purple gluten-free and blue lactose-free ingredient-based summaries. This is a narrow positive-evidence rule, not a negative keyword search or certification; unknown ingredients block inference. Rice-only lists display low-FODMAP ingredient guidance with a serving-size requirement, not a verified product-level rating. Sources are shown in assessment details. A home action is available directly from review/results.

FODMAP cards open serving details. For rice-only ingredient lists, the sheet cites Monash’s 2022 example of 2 plain rice cakes, explicitly as general guidance rather than a validated brand-specific serving or maximum. Gram conversions and high-FODMAP thresholds are not inferred. Package servings are distinguished from tested FODMAP servings.

### Navilo wordmark
The shared Flutter header uses a capital N, modern forest-green lettering and a larger veined sage leaf centred over the i as its dot. The logo is drawn at runtime by NaviloWordmark for sharp scaling and has an accessible brand label. Home, library, profile, criteria and assessment headers share this mark. Brand surfaces use ivory and forest green; dietary result colours remain distinct. The launcher keeps the approved leaf-compass symbol.

### Skin self-assessment and cosmetic fit

Open **Explore your skin type** from the cosmetic home screen or preferences.
Nine single-choice questions assess four skin tendencies: oily, combination,
dry and normal. Question 9 independently records frequent sensitivity. Answers
can be reviewed with Back; Continue requires a selection. The final result is
saved only after **Save and finish**. It stays on the device through
`shared_preferences` and is never included in shared product submissions.
Preferences lets users retake the test or delete its result.

The first eight questions contribute points. Ties use combination → oily → dry
→ normal priority. Oily and dry trigger combination within two points only when
they are the leading two scores; combination within one point of a leading
non-normal score also wins. These are prototype heuristics, not a validated
clinical questionnaire. Bars show raw scores out of 24, not probabilities.

Cosmetic results and saved cosmetic details display **Looks suitable**,
**Take care**, or **Suitability unknown**, with the matched ingredients and
reasons. Matching uses explicit normalized INCI entries, including Turkish case
variants. Fatty alcohols do not match ethanol. Any caution takes precedence over
positive matches; empty, unreviewed or unmatched lists remain unknown. A positive
match is not proof of whole-product safety, efficacy or absence of allergens.
Concentration, formulation, product use and individual response remain unknown.
The initial rules intentionally avoid blanket comedogenicity scores for oils.
Ingredient coverage is limited and requires professional review before release.

Rules v1 (reviewed 2026-10-12) are conservative implementation heuristics informed
by general American Academy of Dermatology guidance:
- [Choosing moisturizers](https://www.aad.org/public/everyday-care/skin-care-basics/dry/pick-moisturizer)
- [Oily skin care](https://www.aad.org/public/everyday-care/skin-care-basics/dry/oily-skin)
- [Dry skin care and moisturizing ingredients](https://www.aad.org/public/everyday-care/skin-care-basics/care/winter-skin-survival-kit)
- [Fragrance and sensitive skin](https://www.aad.org/public/everyday-care/skin-care-basics/care/skin-care-for-men)

These sources do not validate this questionnaire or this product classifier.
Unit and widget tests in `test/skin_test.dart` cover scoring, sensitivity,
invalid inputs, local persistence, ingredient boundaries and navigation.

The cosmetics catalogue includes 13 individually sourced Golden Rose Velvet Matte lipsticks, with possible pigments stored separately. See the [foundation/lipstick submission audit](docs/SUBMITTED_MAKEUP_AUDIT_20261013.md) for invalid, conflicting and pending submitted records.

Golden Rose Dipliner and Dream Eyes 401–410 are also available offline using official product-specific INCI/GTIN evidence. See the [eyeliner submission audit](docs/SUBMITTED_EYELINER_AUDIT_20261013.md).

Rimmel Kind & Free Clean Mascara Black is available using manufacturer INCI and independently matched retail GTIN evidence. See the [100-product Rimmel audit](docs/SUBMITTED_RIMMEL_AUDIT_20261013.md) for regional evidence and unresolved submissions.
