  # AI Reply Assistant Implementation Plan (Roadmap)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** একটা Flutter Android app, যেটা WhatsApp/Messenger notification থেকে মেসেজ ধরে, Claude (বা Mock Claude) দিয়ে ব্যবহারকারীর ধরনে উত্তরের সাজেশন বানায়, জরুরি মেসেজে alarm বাজায়, আর নিয়ম মেনে auto-reply পাঠায় — আর QA testing-এর জন্য Test Mode, Mock ও Log সহ।

**Architecture:** Kotlin-এর `NotificationListenerService` মেসেজ ধরে ও notification-এর Reply action জমা রাখে; একটা headless Flutter engine (`backgroundMain`) app বন্ধ থাকলেও Dart pipeline চালায়। Dart-এ বিশুদ্ধ (pure) domain নিয়ম (triage, auto-reply policy, parser, cost) আলাদা, যাতে unit test সহজ হয়; `ReplyEngine` interface-এর পেছনে আসল Claude ও Mock দুটোই বসে। UI আর background engine একই drift database (isolate-এ shared) পড়ে/লেখে।

**Tech Stack:** Flutter (Dart SDK ^3.14), Kotlin, flutter_riverpod 3, go_router, drift + drift_flutter, shared_preferences, flutter_secure_storage, flutter_local_notifications, http, file_picker, share_plus, intl, mocktail; Anthropic Messages API (raw HTTP — Dart-এর অফিসিয়াল SDK নেই)।

**Spec:** `docs/superpowers/specs/2026-12-16-ai-reply-assistant-design.md`

**ব্যবহারকারীর আগের project-এর ধরন মানা হবে:** `G:\month-expense-tracker-app` — `lib/app/` (app, router, theme), `lib/core/`, `lib/features/<feature>/{data,domain,presentation}`, `TestId` widget (Semantics.identifier + ValueKey, snake_case id), test ফোল্ডার lib-এর মতো সাজানো, `test/flows/` এ flow test।

## Target Device

- Redmi 11 (Xiaomi), HyperOS 1.0.8 (TGCMIXM), Android 13 (TKQ1.221114.001)। spike ও সব আসল-ফোন পরীক্ষা এই ফোনে।
- Xiaomi background app আক্রমণাত্মকভাবে বন্ধ করে → onboarding-এ বাধ্যতামূলক ধাপ: **Autostart** চালু, **Battery saver → No restrictions**, recents-এ app **lock**।
- HyperOS-এ USB দিয়ে install-এর জন্য Developer options-এ **USB debugging** ও **Install via USB** চালু করতে হয় (Mi account sign-in লাগতে পারে)।
- Android 13: `POST_NOTIFICATIONS` runtime অনুমতি লাগবে; ফাইল থেকে sideload করা APK-তে Notification Access "Restricted setting" হিসেবে আটকাতে পারে (App info → ⋮ → Allow restricted settings) — `flutter install`/adb দিয়ে install করলে সাধারণত হয় না।

## Global Constraints

- শুধু Android। Package: `com.whatsapp`, `com.whatsapp.w4b` (WhatsApp), `com.facebook.orca` (Messenger)।
- Commit message বা PR-এ কোনো Claude attribution (`Co-Authored-By: Claude`) নয়।
- Application id: `io.github.rupadey404.ai_reply_assistant`; project folder: `G:\ai-reply-assistant`; compileSdk 37 (flutter_local_notifications-এর জন্য, আগের project-এর মতো), JVM 17।
- API key না থাকলে AI মোড = Mock; Mock-এ থাকলে UI-তে সবসময় "Mock" চিহ্ন।
- ডিফল্ট model `claude-haiku-5-5`; বিকল্প `claude-sonnet-5-5`। দাম প্রতি ১০ লাখ token: Haiku $0.10 in / $0.50 out, Sonnet $2 in / $10 out।
- API: `POST https://api.anthropic.com/v1/messages`, header `x-api-key`, `anthropic-version: 2026-10-21`, `content-type: application/json`; `output_config: {effort: "low", format: {type: "json_schema", schema: …}}`; `temperature` পাঠানো যাবে না; `stop_reason == "refusal"` আলাদাভাবে সামলাতে হবে।
- মাসিক খরচের সীমা ডিফল্ট $2।
- Auto-reply: global সুইচ ডিফল্ট বন্ধ; শুধু contact-তালিকায় যাদের auto-reply চালু; group-এ কখনো না; শুধু triage = normal; প্রতি contact-এ ১০ মিনিট cooldown (সেটিংসে বদলানো যায়); মেসেজ আসার ২ মিনিটের বেশি পরে তৈরি উত্তর নিজে যাবে না; মূল notification চলে গেলে বাতিল; Test Mode চালু থাকলে আসল মেসেজে auto-reply স্থগিত; পরপর মেসেজ ৫ সেকেন্ড debounce করে একটা উত্তর।
- Triage: keyword নিয়ম **এবং** Claude-এর মত — দুটোর মধ্যে বেশি গুরুতরটা জেতে (urgent > risky > normal)।
- Claude-এ যায় শুধু contact-তালিকার মেসেজ; group/অচেনা/business নয় (তাদের জন্য শুধু keyword triage + alarm/notification)।
- জরুরি alarm: alarm audio usage, DND access থাকলে DND ভেদ করে, সর্বোচ্চ ৬০ সেকেন্ড বা বন্ধ না করা পর্যন্ত।
- AI লেবেল ("🤖") সেটিং, ডিফল্ট বন্ধ।
- প্রতিটা interactive widget `TestId`-এ মোড়া, snake_case id।
- API key শুধু flutter_secure_storage-এ; log-এ কখনো API key লেখা যাবে না।
- প্রথমবার চালুতে গোপনীয়তা নোটিস: মেসেজ Anthropic-এ যায় (আসল মোডে)।

## Review Focus

1. **খুব লম্বা মেসেজ / শুধু ইমোজি / খালি টেক্সট / "📷 Photo"** — pipeline ভাঙবে না; খালি টেক্সটে Claude ডাকা হবে না। (Task 12 test)
2. **একই notification বারবার আসা** (WhatsApp একই মেসেজের notification update করে, group summary notification পাঠায়) — একটা মেসেজ একবারই প্রক্রিয়া হবে; summary notification বাদ। (Task 1 parser test + Task 12 dedupe test)
3. **Claude-এর ভাঙা JSON / ২টার কম বা ৩টার বেশি সাজেশন / অজানা triage মান** — error হিসেবে log, মেসেজ "সাজেশন পাওয়া যায়নি" অবস্থায়, কোনো auto-reply নয়। (Task 8 test)
4. **Reply action আর নেই** (ব্যবহারকারী WhatsApp খুলে পড়েছেন) — Send বোতাম নিষ্ক্রিয়, copy বোতাম কাজ করে, auto-send বাতিল। (Task 12 + Task 14 test)
5. **মাসের সীমা ঠিক পার হওয়ার মুহূর্ত ও মাস বদল** — সীমায় পৌঁছালে পরের call বন্ধ; নতুন মাসে আবার চালু। (Task 6 test)

---

## Phase 0 — ভিত আর আসল ফোনে পরীক্ষা (spike gate)

### Task 1: Project তৈরি + Kotlin notification parser

**শিখবেন:** Flutter project-এর Android অংশ, Kotlin-এ notification-এর ভেতরের data (extras, MessagingStyle) কীভাবে পড়া হয়, JUnit test।
**আপনি test করবেন:** `flutter test` আর `gradlew test` দুটোই সবুজ কি না।

**Files:**
- Create: Flutter project (`flutter create --org io.github.rupadey404 --project-name ai_reply_assistant --platforms android .`), `.gitignore` (default)
- Create: `lib/core/widgets/test_id.dart` (আগের project থেকে হুবহু কপি)
- Create: `android/app/src/main/kotlin/io/github/rupadey404/ai_reply_assistant/notify/ParsedNotification.kt`
- Create: `android/app/src/main/kotlin/io/github/rupadey404/ai_reply_assistant/notify/NotificationParser.kt`
- Test: `android/app/src/test/kotlin/io/github/rupadey404/ai_reply_assistant/notify/NotificationParserTest.kt`
- Modify: `android/app/build.gradle.kts` (compileSdk 37, JVM 17, `testImplementation("junit:junit:4.13.2")`)
- Modify: `pubspec.yaml` (Tech Stack-এর package-গুলো + dev: `drift_dev`, `build_runner`, `mocktail`, `flutter_lints`)

**Interfaces:**
- Produces (Kotlin): `data class ParsedNotification(val key: String, val app: String /* "whatsapp" | "messenger" */, val sender: String, val text: String, val isGroup: Boolean, val conversationTitle: String?, val postedAtMillis: Long, val hasReplyAction: Boolean, val dedupeId: String)`
- Produces (Kotlin): `object NotificationParser { fun parse(input: RawNotification): ParsedNotification? }` — `RawNotification` হলো test-যোগ্য সাধারণ data class (`packageName, key, postTime, isGroupSummary, title, text, conversationTitle, messages: List<Pair<String,String>> /* sender,text from MessagingStyle */, isGroupConversation, hasRemoteInputAction`)। Android `StatusBarNotification` → `RawNotification` রূপান্তর আলাদা ছোট ফাংশন `RawNotification.from(sbn)` (Task 2-এ ব্যবহার; unit test নয়)।

- [ ] **Step 1: project বানানো, `git init`, dependency যোগ, `flutter pub get`** — Expected: `flutter analyze` কোনো error নয়।
- [ ] **Step 2: failing test লেখা** — `NotificationParserTest`:
  - `ignores_unknown_package` (`com.example.other` → `null`)
  - `ignores_group_summary` (`isGroupSummary=true` → `null`)
  - `parses_whatsapp_single_chat` (title "Rahim", text "kal ashbi?" → sender "Rahim", app "whatsapp", isGroup false)
  - `parses_last_message_from_messaging_style` (messages [("Rahim","hi"),("Rahim","kal ashbi?")] → text "kal ashbi?")
  - `parses_group_sender_and_title` (conversationTitle "Family", isGroupConversation true, last ("Ma","bari ashbi?") → sender "Ma", isGroup true, conversationTitle "Family")
  - `parses_messenger` (`com.facebook.orca` → app "messenger")
  - `same_message_same_dedupe_id` (একই package+conversation+sender+text+postTime দুইবার → একই `dedupeId`)
  - `ignores_empty_text` (text "" এবং messages খালি → `null`)
- [ ] **Step 3: চালানো** — Run: `cd android; .\gradlew.bat testDebugUnitTest` — Expected: FAIL (class নেই)
- [ ] **Step 4: `NotificationParser.parse` লেখা** — dedupeId = SHA-1 of `"$packageName|${conversationTitle ?: sender}|$sender|$text|$postTime"`।
- [ ] **Step 5: আবার চালানো** — Expected: PASS
- [ ] **Step 6: Commit** — `git add -A; git commit -m "Create Flutter project and Kotlin notification parser"`

### Task 1b (CI-1): GitHub Actions — analyze, test, build

**শিখবেন:** CI কী, workflow YAML, job/step, runner, cache, artifact, লাল/সবুজ check পড়া।
**আপনি test করবেন:** নিজে push করে Actions ট্যাবে run দেখা; ইচ্ছা করে একটা test ভেঙে push করে লাল হওয়া দেখা, তারপর ঠিক করা।

**Files:**
- Create: `.github/workflows/ci.yml`

**Interfaces:**
- Trigger: যেকোনো branch-এ `push`, আর `pull_request`; একই branch-এ নতুন run এলে পুরনোটা বাতিল (`concurrency`)।
- Job `build-and-test` (ubuntu-latest), ধাপ: checkout → Java 17 (temurin, Gradle cache) → Flutter 3.50.0 stable (cache) → `flutter pub get` → `flutter analyze` → `flutter test` → `flutter build apk --config-only` (local.properties বানাতে) → `./gradlew :app:testDebugUnitTest` → `flutter build apk --debug` → artifact `app-debug-apk` (৭ দিন) → ফেল হলে Kotlin test report artifact।
- local-এ একই command চালিয়ে যাচাই।

- [ ] **Step 1: `ci.yml` লেখা**
- [ ] **Step 2: local-এ সব command চালানো** — Expected: সব exit 0
- [ ] **Step 3: Commit**; push ব্যবহারকারী নিজে করবেন — Expected: GitHub Actions-এ সবুজ ✓, artifact-এ APK

### Task 2: Listener service, background engine আর Reply পাঠানো — **SPIKE GATE (আসল ফোনে)**

**শিখবেন:** Android service, permission, Flutter platform channel, headless Flutter engine, notification-এর RemoteInput দিয়ে উত্তর পাঠানো।
**আপনি test করবেন (আসল ফোনে):** নিচের gate checklist। এখানেই আপনার ফোনের কোম্পানি আর Android version লাগবে।

**Files:**
- Create: `android/app/src/main/kotlin/io/github/rupadey404/ai_reply_assistant/notify/ReplyListenerService.kt`
- Create: `android/app/src/main/kotlin/io/github/rupadey404/ai_reply_assistant/notify/ReplyActionRegistry.kt`
- Create: `android/app/src/main/kotlin/io/github/rupadey404/ai_reply_assistant/bridge/BridgePlugin.kt`
- Create: `android/app/src/main/kotlin/io/github/rupadey404/ai_reply_assistant/bridge/BackgroundEngine.kt`
- Modify: `android/app/src/main/kotlin/io/github/rupadey404/ai_reply_assistant/MainActivity.kt`
- Modify: `android/app/src/main/AndroidManifest.xml` (service with `BIND_NOTIFICATION_LISTENER_SERVICE`, `POST_NOTIFICATIONS`, `USE_FULL_SCREEN_INTENT`, `ACCESS_NOTIFICATION_POLICY`)
- Create: `lib/platform/native_bridge.dart`, `lib/background_main.dart`
- Create (spike-only, Task 13-এ মুছে ফেলা হবে): `lib/spike/spike_screen.dart`
- Test: `test/platform/native_bridge_test.dart`

**Interfaces:**
- Channel নাম: `ai_reply/bridge` (MethodChannel, দুই দিকেই)।
- Native → Dart method: `onMessage` (argument: `ParsedNotification`-এর map, key-গুলো camelCase হুবহু field নাম), `onNotificationRemoved` (argument: `{key: String}`)।
- Dart → Native method: `sendReply({key, text}) → bool`, `isReplyAvailable({key}) → bool`, `isNotificationAccessGranted() → bool`, `openNotificationAccessSettings()`, `isDndAccessGranted() → bool`, `openDndAccessSettings()`, `rebindListener()`।
- `ReplyActionRegistry`: `put(key, action: Notification.Action)`, `get(key)`, `remove(key)` — মেমোরিতে, notification সরে গেলে remove।
- Dart: `class NativeBridge { Stream<IncomingNotification> get messages; Stream<String> get removedKeys; Future<bool> sendReply(String key, String text); Future<bool> isReplyAvailable(String key); Future<bool> isNotificationAccessGranted(); Future<void> openNotificationAccessSettings(); Future<bool> isDndAccessGranted(); Future<void> openDndAccessSettings(); }` — `IncomingNotification` হলো native map-এর Dart রূপ (Task 3-এর `IncomingMessage` তৈরিতে ব্যবহার)।
- `@pragma('vm:entry-point') void backgroundMain()` in `lib/background_main.dart` — service চালু হলে `BackgroundEngine` এটা চালায় এবং `FlutterEngineCache`-এ `"background"` নামে রাখে। UI engine চালু থাকলেও মেসেজ শুধু background engine-এ যায় (একটাই pipeline)।
- Native দিক: engine প্রস্তুত না হলে আসা মেসেজ মেমোরি-queue-তে রাখা, engine প্রস্তুত হলে (`ready` call Dart থেকে) পাঠানো।

- [ ] **Step 1: failing test** — `native_bridge_test.dart`: `TestDefaultBinaryMessengerBinding` দিয়ে channel mock করে — `sendReply calls native with key and text` (method name ও arguments যাচাই), `onMessage map becomes IncomingNotification` (সব field), `onNotificationRemoved emits key`।
- [ ] **Step 2: চালানো** — `flutter test test/platform/native_bridge_test.dart` — Expected: FAIL
- [ ] **Step 3: `NativeBridge` লেখা** — Expected: PASS
- [ ] **Step 4: Kotlin service, registry, bridge, background engine, manifest লেখা**; `sendReply` = action-এর `RemoteInput`-এ text বসিয়ে `RemoteInput.addResultsToIntent` + `actionIntent.send(context, 0, intent)`।
- [ ] **Step 5: spike screen** — notification access বোতাম, আসা মেসেজের তালিকা (background engine → `shared_preferences`-এ শেষ ২০টা লিখে, UI প্রতি ২ সেকেন্ডে পড়ে — শুধু spike-এর জন্য), প্রতিটায় "Reply: test ok" বোতাম।
- [ ] **Step 6: build** — `flutter build apk --debug` — Expected: `build\app\outputs\flutter-apk\app-debug.apk` তৈরি।
- [ ] **Step 7: SPIKE GATE — ব্যবহারকারীর আসল ফোনে (USB debugging, `flutter install`)**, প্রতিটার ফল লিখে রাখা:
  1. app খোলা অবস্থায় WhatsApp মেসেজ তালিকায় আসে
  2. app recent থেকে সরিয়ে দেওয়ার পর WhatsApp মেসেজ আসে (পরে app খুললে তালিকায় দেখা যায়)
  3. WhatsApp-এ "Reply: test ok" পৌঁছায়
  4. Messenger-এ ১ ও ৩
  5. ফোন restart-এর পর ২
  - সব পাস → পুরো plan চলবে।
  - শুধু Messenger-এর ৩ ফেল → spec অনুযায়ী Messenger = সাজেশন + copy; Task 14-এ Messenger-এ Send বোতাম লুকানো।
  - ৩ দুটোতেই ফেল → v1 = সাজেশন + copy; auto-reply UI লুকানো, Task 4-এর policy তবু থাকবে।
  - ২ বা ৫ ফেল → আগে Redmi-তে Autostart চালু, Battery saver "No restrictions", recents-এ lock করে আবার পরীক্ষা (এগুলো Task 13-এর onboarding-এ যাবে); তারপরও ফেল হলে ব্যবহারকারীকে জানিয়ে থামা।
- [ ] **Step 8: Commit** — `git commit -am "Add notification listener, background engine and reply bridge"`

## Phase 1 — বিশুদ্ধ নিয়ম (pure Dart, TDD)

### Task 3: Model আর keyword triage

**শিখবেন:** domain model, enum, test-first লেখা।
**আপনি test করবেন:** test case পড়ে দেখা — কোন বাংলা/Banglish শব্দ বাদ পড়েছে? (QA-র boundary চিন্তা)

**Files:**
- Create: `lib/core/domain/enums.dart`, `lib/core/domain/incoming_message.dart`
- Create: `lib/features/triage/domain/keyword_triage.dart`
- Test: `test/features/triage/keyword_triage_test.dart`

**Interfaces:**
- Produces: `enum MessageApp { whatsapp, messenger }`, `enum MessageSource { real, fake }`, `enum TriageLevel { normal, risky, urgent }` (এই ক্রমেই — index দিয়ে তুলনা), `enum AiMode { mock, claude }`
- Produces: `class IncomingMessage { final String id /* dedupeId */; final String notificationKey; final MessageApp app; final String sender; final String text; final bool isGroup; final String? conversationTitle; final DateTime receivedAt; final MessageSource source; }` + `factory IncomingMessage.fromNotification(IncomingNotification n)` + `String get contactKey => '${app.name}:${conversationTitle ?? sender}'`
- Produces: `class TriageResult { final TriageLevel level; final List<String> matched; }`, `TriageResult keywordTriage(String text)`, `TriageLevel worst(TriageLevel a, TriageLevel b)`

- [ ] **Step 1: failing test** — case-insensitive, বাংলা ও Banglish:
  - urgent: `"ami hospital e"`, `"হাসপাতালে আছি"`, `"accident hoise"`, `"এখনই ফোন দাও"`, `"call me now"`, `"emergency"`, `"jaldi phone de"`
  - risky: `"500 taka pathabi?"`, `"টাকা লাগবে"`, `"bkash e pathao"`, `"OTP ta bolo"`, `"password ki?"`, `"promise kor"`, `"কথা দাও"`
  - normal: `"kal khela dekhte jabi?"`, `"😂😂"`, `""`
  - urgent আর risky একসাথে (`"hospital e, taka lagbe"`) → urgent; `matched` এ দুটো শব্দই
  - `worst(normal, risky) == risky`, `worst(urgent, risky) == urgent`
- [ ] **Step 2: চালানো** — `flutter test test/features/triage` — Expected: FAIL
- [ ] **Step 3: লেখা** — keyword তালিকা `const` list হিসেবে একই ফাইলে; মিল = lowercase করে substring।
- [ ] **Step 4: চালানো** — Expected: PASS
- [ ] **Step 5: Commit**

### Task 4: Auto-reply policy আর debouncer

**শিখবেন:** ব্যবসার নিয়মকে একটা ফাংশনে রাখা, যাতে প্রতিটা নিয়ম আলাদা করে test করা যায়।
**আপনি test করবেন:** decision table — প্রতিটা নিয়ম ভাঙলে কোন `reason` আসে।

**Files:**
- Create: `lib/features/autoreply/domain/auto_reply_policy.dart`, `lib/features/autoreply/domain/debouncer.dart`
- Test: `test/features/autoreply/auto_reply_policy_test.dart`, `test/features/autoreply/debouncer_test.dart`

**Interfaces:**
- Consumes: `IncomingMessage`, `TriageLevel` (Task 3)
- Produces: `enum BlockReason { globalOff, contactNotEnabled, group, notNormal, testModeRealMessage, cooldown, tooLate, notificationGone, sendingUnsupported }`
- Produces: `class AutoReplyInput { IncomingMessage message; TriageLevel triage; bool globalEnabled; bool contactAutoReply; bool testMode; DateTime? lastAutoReplyAt; Duration cooldown; DateTime now; bool notificationActive; bool sendingSupported; }`
- Produces: `class AutoReplyDecision { final bool send; final BlockReason? reason; }`, `AutoReplyDecision decideAutoReply(AutoReplyInput i)`
- Produces: `const maxReplyAge = Duration(minutes: 2); const defaultCooldown = Duration(minutes: 10); const debounceWindow = Duration(seconds: 5);`
- Produces: `class Debouncer<T> { Debouncer(this.window, this.onFlush); void add(String key, T item); void dispose(); }` — `onFlush(String key, List<T> items)`; key প্রতি শেষ item-এর `window` পরে flush।

- [ ] **Step 1: failing test** — সব শর্ত পূরণ হলে `send == true`; তারপর প্রতিটা `BlockReason`-এর জন্য একটা test, যেখানে শুধু ওই একটা শর্ত ভাঙা: `tooLate` (now = receivedAt + 2m1s), ঠিক ২ মিনিটে এখনো পাঠানো যায়; `cooldown` (last = now − 9m59s) আর ঠিক ১০ মিনিটে চলে; `testModeRealMessage` (testMode true, source real) কিন্তু testMode true + source fake → send; একাধিক শর্ত ভাঙলে enum-এর ক্রমে প্রথমটা।
  Debouncer (`fake_async`): ৩টা item ৫ সেকেন্ডের মধ্যে → একবার flush ৩টা নিয়ে; দুই key আলাদা flush; window পার হলে নতুন batch।
- [ ] **Step 2: চালানো** — Expected: FAIL
- [ ] **Step 3: লেখা** — নিয়ম `BlockReason`-এর ক্রমে পরীক্ষা।
- [ ] **Step 4: চালানো** — Expected: PASS
- [ ] **Step 5: Commit**

### Task 5: WhatsApp "Export chat" parser

**শিখবেন:** লেখা ফাইল parse করা, বিভিন্ন তারিখ-ফরম্যাট।
**আপনি test করবেন:** আপনার নিজের একটা export ফাইল (ব্যক্তিগত তথ্য মুছে) দিয়ে ফল মেলানো।

**Files:**
- Create: `lib/features/import/domain/whatsapp_export_parser.dart`
- Test: `test/features/import/whatsapp_export_parser_test.dart`

**Interfaces:**
- Produces: `class ChatLine { final DateTime time; final String author; final String text; }`, `List<ChatLine> parseWhatsAppExport(String content)`, `List<String> ownerMessages(List<ChatLine> lines, String ownerName, {int max = 200})` (সবচেয়ে নতুনগুলো আগে)

- [ ] **Step 1: failing test** — ফরম্যাট: `12/16/26, 9:41 PM - Rupa: kire` ; `16/12/2026, 21:41 - Rupa: kire` ; `[16/12/26, 9:41:05 PM] Rupa: kire` ; narrow no-break space (`\u202f`) AM/PM-এর আগে; একাধিক লাইনের মেসেজ (পরের লাইন আগেরটার সাথে জোড়া); system লাইন (`Messages and calls are end-to-end encrypted…`, author ছাড়া) বাদ; `<Media omitted>` বাদ; `This message was deleted` বাদ; `ownerMessages` শুধু owner-এর, `max` মানা।
- [ ] **Step 2: চালানো** — Expected: FAIL
- [ ] **Step 3: লেখা** — লাইনের শুরু regex দিয়ে চেনা; dd/mm বনাম mm/dd: প্রথম সংখ্যা ১২-এর বেশি কোনো লাইনে থাকলে পুরো ফাইল dd/mm, নইলে mm/dd।
- [ ] **Step 4: চালানো** — Expected: PASS
- [ ] **Step 5: Commit**

### Task 6: খরচ হিসাব আর মাসিক সীমা

**শিখবেন:** token থেকে টাকার হিসাব।
**আপনি test করবেন:** সীমার ঠিক কিনারা (boundary value analysis)।

**Files:**
- Create: `lib/features/ai/domain/pricing.dart`
- Test: `test/features/ai/pricing_test.dart`

**Interfaces:**
- Produces: `enum ClaudeModel { haiku55('claude-haiku-5-5', 0.10, 0.50), sonnet55('claude-sonnet-5-5', 2.0, 10.0); final String id; final double inPerMTok; final double outPerMTok; }`
- Produces: `double costUsd(ClaudeModel m, int inputTokens, int outputTokens)`, `bool canSpend({required double spentThisMonth, required double monthlyCapUsd})` (spent < cap), `String monthKey(DateTime t)` (`"2026-12"`), `const defaultMonthlyCapUsd = 2.0;`

- [ ] **Step 1: failing test** — `costUsd(haiku55, 1000000, 0) == 0.10`; `costUsd(sonnet55, 3000, 300) ≈ 0.009`; `canSpend(1.99, 2.0) == true`; `canSpend(2.0, 2.0) == false`; `monthKey(DateTime(2026,12,31,23,59)) == "2026-12"`, `monthKey(DateTime(2027,1,1)) == "2027-01"`।
- [ ] **Step 2–4: FAIL → লেখা → PASS**
- [ ] **Step 5: Commit**

## Phase 2 — AI অংশ

### Task 7: Prompt builder, `ReplyEngine` আর Mock Claude

**শিখবেন:** interface-এর পেছনে আসল/নকল বদলানো (dependency inversion) — QA-তে mock কেন কাজে লাগে।
**আপনি test করবেন:** প্রতিটা Mock scenario বেছে ফল দেখা।

**Files:**
- Create: `lib/features/ai/domain/reply_engine.dart`, `lib/features/ai/domain/prompt_builder.dart`, `lib/features/ai/data/mock_reply_engine.dart`
- Test: `test/features/ai/prompt_builder_test.dart`, `test/features/ai/mock_reply_engine_test.dart`

**Interfaces:**
- Produces: `class HistoryItem { final bool fromMe; final String text; final DateTime time; }`
- Produces: `class ReplyRequest { final List<IncomingMessage> messages /* debounced batch */; final String contactNote; final String globalStyleNote; final List<String> styleExamples; final List<HistoryItem> history; final ClaudeModel model; }`
- Produces: `class ReplyResult { final List<String> suggestions /* 2–3 */; final TriageLevel triage; final String reason; final int inputTokens; final int outputTokens; }`
- Produces: `sealed class ReplyError implements Exception` → `ReplyTimeout`, `ReplyNetwork`, `ReplyApiError(int status, String message)`, `ReplyBadOutput(String raw)`, `ReplyRefused(String? category)`
- Produces: `abstract class ReplyEngine { Future<ReplyResult> generate(ReplyRequest r); }`
- Produces: `enum MockScenario { normal, slow, apiError, offline, brokenOutput, flagUrgent, flagRisky }`, `class MockReplyEngine implements ReplyEngine { MockReplyEngine({required MockScenario Function() scenario, Duration slowDelay = const Duration(seconds: 10)}); }` — normal: ৩টা স্থির Banglish সাজেশন, triage normal, tokens (3000, 300); slow: `slowDelay` পর normal; apiError: `ReplyApiError(500, 'mock')`; offline: `ReplyNetwork`; brokenOutput: `ReplyBadOutput('{oops')`; flagUrgent/flagRisky: triage বদল।
- Produces: `class BuiltPrompt { final String system; final List<Map<String, Object>> messages; final Map<String, Object> outputSchema; }`, `BuiltPrompt buildPrompt(ReplyRequest r, {int maxHistory = 12, int maxExamples = 20})`
- outputSchema: object `{suggestions: array of string (minItems 2, maxItems 3), triage: enum ["normal","risky","urgent"], reason: string}`, `additionalProperties: false`, সব required।

- [ ] **Step 1: failing test (prompt)** — system-এ `contactNote`, `globalStyleNote`, প্রতিটা style example আছে; history সর্বোচ্চ `maxHistory` (সবচেয়ে নতুনগুলো), পুরনো থেকে নতুন ক্রমে; examples সর্বোচ্চ `maxExamples`; batch-এর সব মেসেজ শেষ user বার্তায়; group হলে sender নাম ও group নাম থাকে; system-এ নির্দেশ আছে: জরুরি/টাকা/প্রতিশ্রুতি/গোপন তথ্য চিনে triage দিতে, আর ব্যবহারকারীর ভাষা (বাংলা/Banglish/English) মেনে উত্তর।
- [ ] **Step 2: failing test (mock)** — প্রতিটা scenario-র ফল/error; slow-এ `fake_async` দিয়ে delay যাচাই।
- [ ] **Step 3: FAIL যাচাই → লেখা → PASS**
- [ ] **Step 4: Commit**

### Task 8: আসল Claude engine (raw HTTP)

**শিখবেন:** REST API call, header, JSON schema-বাঁধা উত্তর, error ভাগ করা।
**আপনি test করবেন:** (credit থাকলে) ৫–১০টা আসল মেসেজে উত্তরের মান — বাকি সব fake HTTP দিয়ে।

**Files:**
- Create: `lib/features/ai/data/claude_reply_engine.dart`
- Test: `test/features/ai/claude_reply_engine_test.dart`

**Interfaces:**
- Consumes: `buildPrompt`, `ReplyEngine`, `ReplyError`, `ClaudeModel` (Task 6–7)
- Produces: `class ClaudeReplyEngine implements ReplyEngine { ClaudeReplyEngine({required http.Client client, required Future<String?> Function() apiKey, Duration timeout = const Duration(seconds: 30)}); }`
- Request body: `{model: r.model.id, max_tokens: 1024, system, messages, output_config: {effort: "low", format: {type: "json_schema", schema: outputSchema}}}`; Global Constraints-এর header।
- Response: `content`-এর প্রথম `type == "text"` block JSON parse; `usage.input_tokens`, `usage.output_tokens`।

- [ ] **Step 1: failing test** (`MockClient` from `package:http/testing.dart`) — সঠিক URL, header (`x-api-key`, `anthropic-version: 2026-10-21`), body-তে `model`, `output_config.format.type == "json_schema"`, কোনো `temperature` নেই; সফল উত্তর → `ReplyResult` (suggestions, triage, tokens); `stop_reason: "refusal"` → `ReplyRefused`; HTTP 401/429/500 → `ReplyApiError(status)`; timeout → `ReplyTimeout`; `SocketException` → `ReplyNetwork`; ভাঙা JSON / ১টা সাজেশন / ৪টা সাজেশন / অজানা triage → `ReplyBadOutput`; API key `null` → `ReplyApiError(401, 'no key')` এবং কোনো HTTP call হয় না।
- [ ] **Step 2–4: FAIL → লেখা → PASS**
- [ ] **Step 5: Commit**

## Phase 3 — Data

### Task 9: Drift database ও repository

**শিখবেন:** SQLite table, stream query, দুই isolate থেকে একই DB।
**আপনি test করবেন:** in-memory DB test সবুজ।

**Files:**
- Create: `lib/core/database/tables.dart`, `lib/core/database/app_database.dart` (+ generated `.g.dart`), `lib/core/database/database_provider.dart`
- Create: `lib/features/inbox/data/messages_repository.dart`, `lib/features/contacts/data/contacts_repository.dart`, `lib/features/logs/data/log_repository.dart`, `lib/features/ai/data/usage_repository.dart`
- Test: `test/core/app_database_test.dart`, `test/features/inbox/messages_repository_test.dart`, `test/features/contacts/contacts_repository_test.dart`, `test/features/logs/log_repository_test.dart`, `test/features/ai/usage_repository_test.dart`

**Interfaces:**
- Tables: `Messages(id TEXT pk /* dedupeId */, notificationKey, app, sender, conversationTitle?, contactKey, text, isGroup, source, receivedAt, triage?, triageReason?, status /* MessageStatus */, suggestionsJson?, sentText?, sentAt?, notificationActive bool)`; `Contacts(contactKey pk, displayName, app, enabled bool /* Claude-এ যাবে */, autoReply bool, note, lastAutoReplyAt?)`; `StyleExamples(id auto, contactKey? /* null = সাধারণ */, text, source /* import|sent */, createdAt)`; `LogEntries(id auto, messageId?, time, stage, detail)`; `Usage(month pk, inputTokens, outputTokens, costUsd)`।
- Produces: `enum MessageStatus { received, waitingAi, suggested, noAi /* তালিকার বাইরে বা সীমা পার */, aiFailed, sent, autoSent }`
- Produces: `MessagesRepository { Future<bool> insertIfNew(IncomingMessage m); Future<void> setTriage(String id, TriageLevel l, String reason); Future<void> setSuggestions(String id, List<String> s); Future<void> setStatus(String id, MessageStatus s); Future<void> markSent(String id, String text, {required bool auto}); Future<void> markNotificationGone(String notificationKey); Stream<List<MessageRow>> watchInbox(); Future<List<HistoryItem>> history(String contactKey, {int limit = 12}); }`
- Produces: `ContactsRepository { Future<ContactRow?> get(String contactKey); Future<void> upsertSeen(String contactKey, String displayName, MessageApp app); Future<void> update(String contactKey, {bool? enabled, bool? autoReply, String? note}); Future<void> setLastAutoReply(String contactKey, DateTime t); Stream<List<ContactRow>> watchAll(); }`
- Produces: `StyleRepository` (একই ফাইল `contacts_repository.dart`-এ): `Future<void> addExamples(String? contactKey, List<String> texts, String source); Future<List<String>> examplesFor(String contactKey, {int max = 20})` (contact-এর আগে, তারপর সাধারণ)।
- Produces: `LogRepository { Future<void> log(String? messageId, String stage, String detail); Stream<List<LogRow>> watch({String? messageId}); Future<String> exportJson(); }` — `log` এ detail-এর মধ্যে `sk-ant-` দিয়ে শুরু যেকোনো টোকেন `***` দিয়ে ঢাকা।
- Produces: `UsageRepository { Future<double> spentThisMonth(DateTime now); Future<void> add(DateTime now, int inTok, int outTok, double cost); }`
- DB: `driftDatabase(name: 'ai_reply', native: const DriftNativeOptions(shareAcrossIsolates: true))`; test-এ `NativeDatabase.memory()`।

- [ ] **Step 1: failing test** — `insertIfNew` একই id দুইবার → দ্বিতীয়বার `false`; `markNotificationGone` ওই key-এর সব মেসেজ `notificationActive=false`; `history` সীমা ও ক্রম; `upsertSeen` নতুন contact `enabled=false, autoReply=false`; `examplesFor` ক্রম; log-এ `sk-ant-abc123` → `***`; usage মাস আলাদা।
- [ ] **Step 2: `dart run build_runner build -d`; FAIL যাচাই → লেখা → PASS**
- [ ] **Step 3: Commit**

### Task 10: সেটিংস

**শিখবেন:** সাধারণ সেটিংস বনাম গোপন জিনিস (API key) আলাদা রাখা।

**Files:**
- Create: `lib/features/settings/data/app_settings.dart`, `lib/features/settings/data/settings_providers.dart`
- Test: `test/features/settings/app_settings_test.dart`

**Interfaces:**
- Produces: `class AppSettings { bool autoReplyEnabled=false; bool testMode=false; MockScenario mockScenario=normal; ClaudeModel model=haiku55; double monthlyCapUsd=2.0; Duration cooldown=10m; String globalStyleNote=''; bool aiLabel=false; bool alarmEnabled=true; String alarmSound='default'; bool onboardingDone=false; String? ownerName; }`
- Produces: `class SettingsStore { Future<AppSettings> load(); Future<void> save(AppSettings s); Future<String?> apiKey(); Future<void> setApiKey(String? k); }` — সাধারণগুলো shared_preferences, key flutter_secure_storage-এ।
- Produces: `AiMode effectiveAiMode({required bool hasApiKey, required MessageSource source})` — key নেই → mock; `source == fake` → mock (spec: Mock শুধু নকল মেসেজের জন্য); নইলে claude। Test Mode চালু থাকলেও আসল মেসেজ আসল Claude পায় (key থাকলে) — শুধু auto-reply স্থগিত (Task 4)।

- [ ] **Step 1: failing test** — ডিফল্ট মান; save/load ফেরত একই; `effectiveAiMode` তিনটা ক্ষেত্র (key নেই+real → mock, key+fake → mock, key+real → claude) (`SharedPreferences.setMockInitialValues`, secure storage-এর জন্য mocktail fake)।
- [ ] **Step 2–4: FAIL → লেখা → PASS → Commit**

## Phase 4 — Pipeline আর alarm

### Task 11: Alert service (alarm ও notification)

**শিখবেন:** Android notification channel, alarm শব্দ, full-screen intent, DND।
**আপনি test করবেন:** ফোন silent রেখে জরুরি নকল মেসেজ (Task 16-এর পর)।

**Files:**
- Create: `lib/features/alerts/data/alert_service.dart`
- Test: `test/features/alerts/alert_service_test.dart`

**Interfaces:**
- Produces: `abstract class Alerts { Future<void> init(); Future<void> urgent(IncomingMessage m); Future<void> suggestionsReady(int count); Future<void> notice(String title, String body); }`, `class LocalNotificationAlerts implements Alerts` (flutter_local_notifications)।
- Channels: `urgent_alarm` (Importance.max, `AudioAttributesUsage.alarm`, `additionalFlags: [4] /* FLAG_INSISTENT */`, `fullScreenIntent: true`, `timeoutAfter: 60000`, `channelBypassDnd: true`); `suggestions` (Importance.defaultImportance); `notices` (Importance.low)।

- [ ] **Step 1: failing test** — `FlutterLocalNotificationsPlugin` mocktail দিয়ে: `urgent` ঠিক channel id, timeout 60000, fullScreenIntent; `suggestionsReady(3)` body-তে "3"।
- [ ] **Step 2–4: FAIL → লেখা → PASS → Commit**

### Task 12: Message pipeline

**শিখবেন:** সব অংশ জোড়া লাগানো; প্রতিটা ধাপে log।
**আপনি test করবেন:** log পড়ে প্রতিটা মেসেজের যাত্রা মেলানো।

**Files:**
- Create: `lib/features/pipeline/domain/reply_sender.dart`, `lib/features/pipeline/data/message_pipeline.dart`
- Modify: `lib/background_main.dart` (pipeline তৈরি ও `NativeBridge.messages` শোনা)
- Test: `test/features/pipeline/message_pipeline_test.dart`

**Interfaces:**
- Consumes: Task 2–11-এর সব interface।
- Produces: `abstract class ReplySender { Future<bool> send(IncomingMessage m, String text); Future<bool> isAvailable(IncomingMessage m); }`, `class NativeReplySender` (NativeBridge; Messenger-এ spike ফল অনুযায়ী `isAvailable` false), `class LogOnlyReplySender` (log-এ লেখে, `true` ফেরত)। pipeline `source == fake` হলে LogOnly, নইলে Native ব্যবহার করে।
- Produces: `class MessagePipeline { MessagePipeline({…সব dependency…, DateTime Function() clock = DateTime.now}); Future<void> onIncoming(IncomingMessage m); Future<void> onNotificationRemoved(String key); Future<bool> sendManual(String messageId, String text); Future<void> retryFailed(); }`
- প্রবাহ (`onIncoming`): `insertIfNew` (false হলে থামো) → `upsertSeen` → keyword triage, `setTriage` → urgent হলে `alerts.urgent` → খালি টেক্সট / contact `enabled == false` / group-এ contact disabled / `!canSpend` → status `noAi`, থামো → debouncer-এ যোগ → flush-এ: status `waitingAi`, engine (`effectiveAiMode(hasApiKey, message.source)` অনুযায়ী Claude না Mock), cost যোগ (শুধু Claude মোডে) → `worst(keyword, ai)` দিয়ে triage update (urgent নতুন হলে alarm) → `setSuggestions`, `suggestionsReady` → `decideAutoReply` (`now = clock()`, `notificationActive` DB থেকে) → send হলে প্রথম সাজেশন (+ aiLabel হলে " 🤖") পাঠাও, `markSent(auto: true)`, `setLastAutoReply`, sent text `StyleExamples`-এ নয় (শুধু manual send শেখায়) → প্রতিটা ধাপে `log`।
- error: `ReplyError` → status `aiFailed`, log, `notice`; `retryFailed` = `aiFailed` মেসেজ আবার engine-এ, কিন্তু auto-reply `tooLate` নিয়মে আটকাবে।
- `sendManual`: sender দিয়ে পাঠানো, সফল হলে `markSent(auto:false)` আর text `StyleExamples`-এ (`source: sent`)।

- [ ] **Step 1: failing test** (সব fake, in-memory DB, `fake_async`):
  - একই মেসেজ দুইবার → engine একবার
  - disabled contact → `noAi`, engine ডাকা হয় না, তবু urgent keyword-এ alarm
  - সাধারণ মেসেজ, auto off → `suggested`, ৩টা সাজেশন, sender ডাকা হয় না
  - auto on + সব ঠিক → `autoSent`, sender-এ প্রথম সাজেশন
  - Mock `flagRisky` → triage risky, auto-send হয় না, log-এ `notNormal`
  - engine slow (৩ মিনিট) → `suggested` কিন্তু `tooLate`, পাঠানো হয় না
  - ৩টা মেসেজ ৫ সেকেন্ডে → engine একবার, request-এ ৩টা
  - `onNotificationRemoved` পর flush → `notificationGone`
  - সীমা পার → `noAi`, `notice` একবার
  - testMode + real মেসেজ + auto on → পাঠানো হয় না; fake মেসেজ → LogOnly sender
  - খালি টেক্সট ও `"📷 Photo"` → crash নয়; খালিতে engine নয়
  - `ReplyNetwork` → `aiFailed`; `retryFailed` পর `suggested`, auto-send নয়
  - aiLabel true → পাঠানো টেক্সট `" 🤖"` দিয়ে শেষ
  - log-এ কোথাও API key নেই
- [ ] **Step 2–4: FAIL → লেখা → PASS**
- [ ] **Step 5: Commit**

## Phase 5 — স্ক্রিন

প্রতিটা UI task: widget test (`test/flows/…`) আগে, `TestId` দিয়ে খোঁজা; Riverpod provider দিয়ে repository/pipeline দেওয়া; go_router route।

### Task 13: App shell, onboarding, অনুমতি

**শিখবেন:** routing, প্রথমবারের অভিজ্ঞতা, Android settings-এ পাঠানো।
**আপনি test করবেন:** অনুমতি না দিয়ে/দিয়ে, privacy নোটিস, battery optimization নির্দেশনা।

**Files:**
- Create: `lib/main.dart`, `lib/app/app.dart`, `lib/app/router.dart`, `lib/app/theme.dart`, `lib/features/onboarding/presentation/onboarding_screen.dart`
- Delete: `lib/spike/`
- Test: `test/flows/onboarding_flow_test.dart`

**Interfaces:**
- Routes: `/onboarding`, `/` (inbox), `/message/:id`, `/contacts`, `/contacts/:key`, `/settings`, `/test-mode`, `/logs`।
- TestIds: `onboarding_privacy_accept`, `onboarding_grant_post_notifications`, `onboarding_grant_notification_access`, `onboarding_grant_dnd`, `onboarding_battery_help`, `onboarding_owner_name`, `onboarding_done`।
- `onboarding_battery_help` (Xiaomi হলে — `Build.MANUFACTURER` native থেকে) Autostart, Battery saver "No restrictions" ও recents lock-এর ধাপ দেখায়; Autostart পাতা খোলার চেষ্টা (`com.miui.securitycenter` intent), না খুললে App info পাতা। Bridge-এ যোগ: `deviceManufacturer() → String`, `openAutostartSettings() → bool`, `openAppInfo()`।
- Android 13 `POST_NOTIFICATIONS` না দিলে alarm কাজ করবে না — onboarding-এ লাল সতর্কতা।

- [ ] **Step 1: failing flow test** — `onboardingDone=false` → onboarding দেখায়; privacy accept না করলে done নিষ্ক্রিয়; access granted (fake bridge) হলে ✓ চিহ্ন; done → inbox, `onboardingDone=true`।
- [ ] **Step 2–4: FAIL → লেখা → PASS → Commit**

### Task 14: Inbox আর message detail

**শিখবেন:** stream থেকে live তালিকা, অবস্থা অনুযায়ী UI।
**আপনি test করবেন:** প্রতিটা `MessageStatus`-এর চেহারা, edit করে send, notification চলে গেলে আচরণ।

**Files:**
- Create: `lib/features/inbox/presentation/inbox_screen.dart`, `lib/features/inbox/presentation/message_detail_screen.dart`, `lib/features/inbox/presentation/status_labels.dart`
- Test: `test/flows/inbox_flow_test.dart`

**Interfaces:**
- TestIds: `inbox_list`, `inbox_item_<id>`, `inbox_mock_badge`, `detail_suggestion_<n>` (n = 0..2), `detail_reply_field`, `detail_send`, `detail_copy`, `detail_unavailable_banner`, `detail_retry`, `nav_contacts`, `nav_settings`, `nav_logs`।
- urgent মেসেজ তালিকায় উপরে ও লাল চিহ্ন; Mock মোডে `inbox_mock_badge` দৃশ্যমান।

- [ ] **Step 1: failing flow test** — সাজেশন চাপলে field-এ বসে; edit করে send → `pipeline.sendManual` সঠিক টেক্সট; notification gone → `detail_send` নিষ্ক্রিয় ও banner; copy → clipboard; `aiFailed` → `detail_retry`; Mock badge।
- [ ] **Step 2–4: FAIL → লেখা → PASS → Commit**

### Task 15: Contacts আর chat import

**শিখবেন:** তালিকা-ভিত্তিক সেটিংস, ফাইল বেছে নেওয়া।
**আপনি test করবেন:** contact চালু/বন্ধ করার প্রভাব, import-এ ভুল নাম দিলে কী হয়।

**Files:**
- Create: `lib/features/contacts/presentation/contacts_screen.dart`, `lib/features/contacts/presentation/contact_detail_screen.dart`, `lib/features/import/presentation/import_screen.dart`
- Test: `test/flows/contacts_flow_test.dart`

**Interfaces:**
- TestIds: `contacts_list`, `contact_item_<key>`, `contact_enabled_switch`, `contact_autoreply_switch` (enabled বন্ধ থাকলে নিষ্ক্রিয়; group-এ লুকানো), `contact_note_field`, `contact_save`, `contact_import`, `import_owner_name`, `import_pick_file`, `import_result`।
- Import: ফাইল → `parseWhatsAppExport` → `ownerMessages(ownerName)` → `addExamples(contactKey, …, 'import')`; ফলাফল "N টা মেসেজ যোগ হলো"; ০ হলে "এই নামে কোনো মেসেজ পাওয়া যায়নি — export-এ আপনার নাম কী দেখায় দেখুন"।

- [ ] **Step 1: failing flow test** — switch ও note save; import (fake file picker) N সংখ্যা; ভুল নাম → ০-এর বার্তা।
- [ ] **Step 2–4: FAIL → লেখা → PASS → Commit**

### Task 16: Settings, Test Mode আর Log স্ক্রিন

**শিখবেন:** QA-র জন্য tooling বানানো।
**আপনি test করবেন:** এখান থেকেই বাকি সব — নকল মেসেজ দিয়ে পুরো app।

**Files:**
- Create: `lib/features/settings/presentation/settings_screen.dart`, `lib/features/testmode/presentation/test_mode_screen.dart`, `lib/features/logs/presentation/log_screen.dart`
- Test: `test/flows/settings_testmode_flow_test.dart`

**Interfaces:**
- Settings TestIds: `settings_api_key`, `settings_api_key_save`, `settings_model`, `settings_cap`, `settings_cooldown`, `settings_style_note`, `settings_autoreply_global`, `settings_ai_label`, `settings_alarm_enabled`, `settings_alarm_sound`, `settings_test_mode`, `settings_ai_mode_label` (Mock/Claude দেখায়), `settings_spent` (এই মাসের খরচ)।
- Test Mode TestIds: `tm_sender`, `tm_app`, `tm_group`, `tm_group_name`, `tm_text`, `tm_send`, `tm_scenario`, `tm_slow_seconds`। `tm_send` → `IncomingMessage(source: fake, id: uuid, notificationKey: 'fake:<id>')` → `pipeline.onIncoming` (UI isolate থেকে background engine-এ নয় — একই pipeline class, একই DB, UI isolate-এ একটা instance)।
- Log TestIds: `log_list`, `log_filter_message`, `log_export` (share_plus দিয়ে JSON ফাইল)।
- API key field কখনো পুরো key দেখায় না (শেষ ৪ অক্ষর)।

- [ ] **Step 1: failing flow test** — test mode চালু → নকল মেসেজ inbox-এ আসে, log-এ "sent (log only)"; scenario apiError → `aiFailed`; key save → `settings_ai_mode_label` "Claude"; key মুছলে "Mock"; key field-এ পুরো key নেই।
- [ ] **Step 2–4: FAIL → লেখা → PASS → Commit**

### Task 16b (CI-2): Emulator + E2E test (QA-র automation)

**শিখবেন:** CI-তে Android emulator, Appium/Patrol, E2E script, test report।
**আপনি লিখবেন:** E2E script (Appium বা Patrol — আপনার পছন্দ) যেটা Test Mode-এ নকল মেসেজ দিয়ে মূল flow চালায়; আমি workflow আর emulator সেটআপ করব।

**Files:**
- Create: `.github/workflows/e2e.yml` (শুধু `pull_request`-এ — সময় বাঁচাতে)
- Create: `e2e/` (ব্যবহারকারীর script)

**Interfaces:**
- Consumes: Task 13–16-এর TestId-গুলো; Test Mode (`tm_*`), inbox (`inbox_*`), detail (`detail_*`)।
- ন্যূনতম scenario: (১) সাধারণ নকল মেসেজ → inbox-এ আসে, ৩টা সাজেশন; (২) জরুরি নকল মেসেজ → লাল চিহ্ন; (৩) Mock `apiError` → retry বোতাম; (৪) auto-reply চালু + fake → log-এ "sent (log only)"।

## Phase 6 — হস্তান্তর

### Task 17: README, QA গাইড, release build

**শিখবেন:** একটা project কীভাবে অন্যকে (বা নিজেকে) বুঝিয়ে দিতে হয়।
**আপনি test করবেন:** README-এর checklist ধরে পুরো manual test round।

**Files:**
- Create: `README.md`

- [ ] **Step 1: README লেখা** — চালানোর ধাপ (Flutter SDK SSD-তে, `flutter pub get`, `build_runner`, `flutter run`), ফোনে অনুমতি, Mock বনাম Claude, API key কোথায় পাবেন (platform.claude.com; Claude Pro-তে API credit নেই), architecture ছবি (লেখায়), প্রতিটা TestId-এর তালিকা (Appium-এর জন্য), **QA checklist**: প্রতিটা Global Constraint ও Review Focus লাইনের জন্য একটা manual test case (পূর্বশর্ত, ধাপ, প্রত্যাশিত ফল)।
- [ ] **Step 2: সব test** — `flutter analyze; flutter test; cd android; .\gradlew.bat testDebugUnitTest` — Expected: কোনো error/failure নয়।
- [ ] **Step 3: APK** — `flutter build apk --release` (debug signing) — Expected: `build\app\outputs\flutter-apk\app-release.apk`।
- [ ] **Step 4: CD** — `.github/workflows/release.yml`: `main`-এ merge বা `v*` tag হলে release APK বানিয়ে GitHub Release-এ যোগ।
- [ ] **Step 5: Commit** — `git add -A; git commit -m "Add README with QA guide and release workflow"`
