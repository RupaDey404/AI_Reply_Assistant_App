# AI Reply Assistant — Design

তারিখ: 2026-12-16
অবস্থা: খসড়া (অনুমোদনের অপেক্ষায়)

## ১. উদ্দেশ্য ও কেন

একটা Flutter Android app, যেটা WhatsApp আর Messenger-এ আসা মেসেজ পড়বে, Claude (Anthropic API) দিয়ে
ব্যবহারকারীর নিজের লেখার ধরনে উত্তর তৈরি করবে, আর হয় সাজেশন হিসেবে দেখাবে নয়তো (অনুমতি থাকলে)
নিজেই পাঠিয়ে দেবে। জরুরি মেসেজে alarm বাজিয়ে ব্যবহারকারীকে ডাকবে।

কেন: **মূল উদ্দেশ্য শেখা** — ব্যবহারকারী নিজে একটা "advanced level" AI message-reply app কীভাবে বানাতে হয়
তা শিখতে চান, আর একজন QA tester হিসেবে সেটা test করার অভ্যাস করতে চান। আসল বন্ধু-পরিবারের সাথে নিয়মিত
ব্যবহার গৌণ (চাইলে পরে)। তাই:
- testability প্রথম দিন থেকেই design-এর অংশ, আর
- **app পুরোটা আসল Claude API ছাড়াই (Mock Claude দিয়ে) চলবে ও test করা যাবে।** আসল API key ঐচ্ছিক —
  ব্যবহারকারী চাইলে পরে অল্প credit কিনে চালু করবেন (Claude Pro-তে API credit নেই)।
- Roadmap-এর প্রতিটা ধাপে লেখা থাকবে ওই ধাপে কী শেখা হচ্ছে আর ব্যবহারকারী কী test করবেন।

ব্যবহারকারী: একজনই — app-এর মালিক, নিজের ফোনে। Play Store-এ দেওয়া বা অন্যকে বিতরণ করা লক্ষ্য নয়।

## ২. লক্ষ্য (Goals)

1. **মেসেজ ধরা:** WhatsApp (`com.whatsapp`, `com.whatsapp.w4b`) আর Messenger (`com.facebook.orca`)-এর
   notification থেকে পাঠানো ব্যক্তির নাম, মেসেজ, কোন app, সময় বের করা — app বন্ধ থাকলেও।
2. **উত্তর পাঠানো:** notification-এর Reply action (RemoteInput) দিয়ে উত্তর পাঠানো — ব্যবহারকারীর নিজের account থেকে।
3. **নিজের মতো করে লেখা:** ব্যবহারকারীর লেখার ধরন (ভাষা — বাংলা/Banglish/English, দৈর্ঘ্য, ইমোজি, সুর) শেখা:
   - WhatsApp "Export chat" এর .txt ফাইল import করে ব্যবহারকারীর নিজের পাঠানো মেসেজ বের করা
     (import-এর সময় ব্যবহারকারী বলে দেবেন export-এ তাঁর নাম কী হিসেবে দেখায়)।
   - app থেকে ব্যবহারকারী যা পাঠান/সম্পাদনা করে পাঠান, সেগুলো থেকেও শেখা চলতে থাকবে।
   - শেখা মানে model train করা নয় — নির্বাচিত উদাহরণ (few-shot) আর একটা style সারাংশ prompt-এ যাবে।
4. **মানুষ চেনা:** প্রতিটা contact-এর আলাদা profile — সম্পর্ক/নির্দেশনা (যেমন "মা — সম্মান দিয়ে", "বন্ধু — মজা করে"),
   আর সেই contact-এর সাম্প্রতিক কথোপকথন মনে রাখা।
5. **পুরো কথোপকথন বোঝা:** উত্তর তৈরির সময় শুধু শেষ মেসেজ নয়, ওই contact-এর সাম্প্রতিক কয়েকটা মেসেজ
   (আসা ও পাঠানো দুটোই) context হিসেবে যাবে।
6. **গুরুত্ব বোঝা (triage):** প্রতিটা মেসেজ তিন ভাগে পড়বে:
   - **জরুরি** (দুর্ঘটনা, হাসপাতাল, "এখনই ফোন দাও" ইত্যাদি) → জোরে alarm, কখনো auto-reply নয়।
   - **ঝুঁকির** (টাকা-পয়সা, কোনো প্রতিশ্রুতি/কথা দেওয়া, ব্যক্তিগত/গোপন তথ্য, OTP/পাসওয়ার্ড) → সাজেশন শুধু, কখনো auto-reply নয়।
   - **সাধারণ** → সাজেশন, আর ওই contact-এর জন্য auto-reply চালু থাকলে নিজেই পাঠানো।
   - নিরাপত্তার নিয়ম: keyword নিয়ম (বাংলা/Banglish/English) **এবং** Claude-এর মূল্যায়ন — যেকোনো একটা "জরুরি" বা
     "ঝুঁকির" বললেই সেটাই ধরা হবে (বেশি সাবধানী দিকটা জেতে)।
7. **সাজেশন স্ক্রিন:** আসা মেসেজের তালিকা; প্রতিটায় ২-৩টা উত্তরের প্রস্তাব; বেছে নিয়ে, দরকার হলে সম্পাদনা করে Send।
8. **Auto-reply:** global সুইচ (শুরুতে বন্ধ) + প্রতি contact আলাদাভাবে চালু করা।
9. **Alarm/notification:** জরুরি মেসেজে alarm-ধরনের জোরালো শব্দ (আলাদা notification channel)।
   সাধারণ মেসেজে নিজের শান্ত notification ("৩টা নতুন সাজেশন")। শব্দ বেছে নেওয়া ও চালু/বন্ধ করা যাবে।
10. **সেটিংস:** Claude API key (secure storage-এ), সাধারণ লেখার নির্দেশনা, alarm শব্দ, model নির্বাচন।

## ৩. Testability (QA-র জন্য — প্রথম দিন থেকেই)

- **Test Mode:** সেটিংসের সুইচ। চালু থাকলে একটা "নকল মেসেজ" স্ক্রিন — পাঠানোর নাম, app (WhatsApp/Messenger),
  মেসেজ, group কি না বসিয়ে মেসেজ inject করা যাবে। inject করা মেসেজ আসল মেসেজের মতো **একই pipeline** দিয়ে যাবে
  (triage → Claude → সাজেশন/auto-reply → alarm)। Test Mode-এ "পাঠানো" আসল notification-এ যাবে না, log-এ লেখা হবে।
- **Mock Claude:** Test Mode-এ আসল API-এর বদলে নির্দিষ্ট উত্তর। পরিস্থিতি বেছে নেওয়া যাবে: সাধারণ উত্তর, ধীর উত্তর
  (দেরি সেট করা যায়), API error, ইন্টারনেট নেই, অদ্ভুত/ভাঙা উত্তর।
- **Log স্ক্রিন:** প্রতিটা মেসেজের পুরো যাত্রা — এল, triage ফল ও কারণ (কোন keyword/Claude-এর মত), Claude-কে কী গেল,
  কী এল, কী পাঠানো হলো/হলো না ও কেন। Log export (text/JSON ফাইল, share করা যায়)।
- **প্রতিটা interactive element-এ স্থির `Key`** (automated test — Patrol/Appium — এর জন্য)।
- **Unit test:** triage নিয়ম, auto-reply সিদ্ধান্ত, WhatsApp export parser, prompt তৈরি, notification parsing।
- **README-তে QA গাইড:** ফিচার তালিকা, Test Mode কীভাবে ব্যবহার করতে হয়, কী কী test করা উচিত (checklist)।

## ৪. যা লক্ষ্য নয় (Non-goals)

- iPhone সমর্থন (notification পড়া/Reply iOS-এ সম্ভব নয়)।
- WhatsApp/Messenger-এর পুরনো chat history সরাসরি পড়া (শুধু export ফাইল import)।
- ছবি/ভয়েস মেসেজ বোঝা — notification-এ যা লেখা থাকে ("📷 Photo") সেটুকুই।
- Server/backend — app সরাসরি Anthropic API ডাকবে।
- Play Store-এ প্রকাশ, একাধিক ব্যবহারকারী।
- Messenger-এর data export (Facebook JSON) import — v1-এ নয়, পরে যোগ করা যেতে পারে।
- নিজের model train/fine-tune করা।

## ৫. যা হলে ব্যর্থতা (Anti-goals)

- জরুরি বা টাকা-পয়সার মেসেজে নিজে থেকে উত্তর চলে যাওয়া।
- একই contact-কে বারবার auto-reply (দুই bot-এর মধ্যে loop, বা কেউ পরপর ১০টা মেসেজ দিলে ১০টা উত্তর)।
- group chat-এ নিজে থেকে উত্তর যাওয়া।
- ব্যবহারকারীর WhatsApp/Messenger account ঝুঁকিতে পড়া (তাই শুধু অফিসিয়াল app-এর notification Reply, অনানুষ্ঠানিক library নয়)।
- উত্তর পড়ে স্পষ্ট "AI/রোবটের লেখা" মনে হওয়া।
- ব্যাটারি দ্রুত শেষ হওয়া বা app-কে Android মেরে ফেলায় মেসেজ হারিয়ে যাওয়া — নীরবে।

## ৬. সীমাবদ্ধতা (Constraints)

- শুধু Android; ব্যবহারকারীর নিজের Android ফোন।
- Flutter (ব্যবহারকারী আগে Flutter-এ app বানিয়েছেন: `G:\month-expense-tracker-app`, Dart SDK ^3.14)।
  Flutter SDK external SSD-তে আছে — build-এর সময় SSD লাগানো থাকতে হবে।
- Editor: VS Code। Project ফোল্ডার: `G:\claude-message`।
- Notification Access (NotificationListenerService) অনুমতি ব্যবহারকারীকে নিজে দিতে হবে।
- Reply শুধু তখনই পাঠানো যায় যখন মূল notification (ও তার Reply action) এখনো আছে — ব্যবহারকারী WhatsApp খুলে
  মেসেজ পড়ে ফেললে notification চলে যায়, তখন app থেকে Send করা যাবে না। এটা UI-তে স্পষ্ট দেখাতে হবে
  ("এখন আর পাঠানো যাবে না — WhatsApp-এ গিয়ে উত্তর দিন", সঙ্গে উত্তর copy করার বোতাম)।
- Contact-কে চেনা হয় notification-এর নাম দিয়ে (ফোন নম্বর পাওয়া যায় না) — একই নামের দুজনকে আলাদা করা যায় না।
- Claude API key ফোনে থাকবে (একক ব্যবহারকারী, নিজের ফোন — গ্রহণযোগ্য)।
- **গোপনীয়তা:** বন্ধু-পরিবারের মেসেজ Anthropic-এর API-তে যাবে। প্রথমবার চালুর সময় এটা পরিষ্কার জানানো হবে।

## ৭. Approaches (বিবেচিত পথ)

1. **ফোনে Flutter Android app, notification-ভিত্তিক** — ✅ বেছে নেওয়া হয়েছে।
   ব্যবহারকারীর নিজের নম্বর ও Messenger account-এ কাজ করে, alarm ফোনে, server লাগে না, ban-এর ঝুঁকি কম
   (অফিসিয়াল app-ই মেসেজ পাঠায়)। খরচ: পুরনো history পড়া যায় না (export import দিয়ে মেটানো), শুধু Android।
2. **কম্পিউটারে browser automation (WhatsApp Web/Messenger, Playwright)** — বাদ।
   পুরো history পাওয়া যেত, কিন্তু কম্পিউটার সবসময় চালু রাখতে হয়, account আটকে যাওয়ার ঝুঁকি, website বদলালে ভাঙে, alarm ফোনে নয়।
3. **অফিসিয়াল API (WhatsApp Business Cloud API + Messenger Platform) + server** — বাদ।
   Messenger API শুধু Facebook Page-এর জন্য, ব্যক্তিগত account-এ চলে না; WhatsApp-এ আলাদা নম্বর লাগে —
   ফলে বন্ধু-পরিবারের সাধারণ মেসেজে কাজ করে না।

Flutter-এর উপর: ব্যবহারকারী Flutter বেছে নিয়েছেন (Kotlin native app-এর বদলে)।

## ৮. আমার নেওয়া সিদ্ধান্ত (ব্যবহারকারী আপত্তি করতে পারেন)

- **Notification listener ও Reply পাঠানো Kotlin-এ native অংশ হিসেবে**, Flutter-এর সাথে platform channel দিয়ে যুক্ত।
  কারণ: তৃতীয় পক্ষের Flutter package-গুলো background-এ ও Reply পাঠাতে সব সময় নির্ভরযোগ্য নয়; এই অংশটাই app-এর ভিত।
- **প্রথম ধাপ একটা ছোট পরীক্ষা (spike):** app বন্ধ থাকা অবস্থায় WhatsApp ও Messenger-এর notification ধরা, Dart-এ পৌঁছানো,
  আর Reply পাঠানো — আসল ফোনে কাজ করে কি না। এটা না চললে বাকিটা বানানোর আগে পথ বদলাতে হবে।
- **Group chat:** সাজেশন দেখাবে, কিন্তু auto-reply কখনো নয়।
- **Auto-reply-এর সীমা:** প্রতি contact-এ একটা উত্তরের পর অন্তত ১০ মিনিট বিরতি (সেটিংসে বদলানো যায়);
  পরপর কয়েকটা মেসেজ এলে কয়েক সেকেন্ড অপেক্ষা করে একসাথে একটা উত্তর।
- **Model:** ডিফল্ট `claude-haiku-5-5` (দ্রুত, অনেক সস্তা — আনুমানিক ১০০০ মেসেজে আধা ডলারের কম);
  সেটিংসে `claude-sonnet-5-5` বেছে নেওয়া যাবে। triage আর সাজেশন একটাই API call-এ, structured JSON উত্তরে।
- **ডিফল্ট AI মোড = Mock:** API key না থাকলে app Mock Claude দিয়েই সব কাজ করে (একটা স্পষ্ট "Mock" চিহ্ন দেখিয়ে)।
- **কোন মেসেজ Claude-এ যাবে:** শুধু ব্যবহারকারীর যোগ করা contact-তালিকার মেসেজ। group, অচেনা, business account যায় না —
  তাদের জন্য শুধু alarm/notification। মাসিক খরচের সীমা (ডিফল্ট $2), পার হলে Claude ডাকা বন্ধ ও ব্যবহারকারীকে জানানো।
  খরচ গোনা হবে API উত্তরের `usage` থেকে।
- **Spike আংশিক সফল হলে:** Messenger-এ Reply না চললে v1 শুধু WhatsApp-এ পাঠাবে (Messenger-এ সাজেশন + copy)।
  কোথাও Reply না চললে v1 "সাজেশন + copy" পর্যন্ত — শেখা ও QA-র উদ্দেশ্যে এটাও গ্রহণযোগ্য।
- **জরুরি alarm:** silent/Do Not Disturb ভেদ করে বাজবে (একবার DND access অনুমতি; না দিলে স্বাভাবিক জোরালো notification),
  বন্ধ না করা পর্যন্ত বা সর্বোচ্চ ১ মিনিট, নতুন জরুরি মেসেজে আবার।
- **AI লেবেল:** auto-reply-এর শেষে ছোট একটা চিহ্ন (যেমন "🤖") যোগ করার সেটিং থাকবে, ডিফল্ট **বন্ধ**।
- **Test Mode ও আসল মেসেজ:** প্রতিটা মেসেজে একটা "উৎস" চিহ্ন থাকবে (আসল / নকল)। Mock Claude ও "শুধু log-এ পাঠানো"
  কেবল নকল মেসেজের জন্য। Test Mode চালু থাকার সময় আসল মেসেজ স্বাভাবিকভাবে সাজেশন পাবে, কিন্তু **auto-reply স্থগিত** থাকবে
  (test চলাকালীন আসল মানুষের কাছে কিছু চলে না যায়)।
- **পুরনো উত্তর আর নিজে যাবে না:** মেসেজ আসার ২ মিনিটের মধ্যে উত্তর তৈরি না হলে (offline, API error, retry) সেটা আর
  auto-send হবে না, শুধু সাজেশন। cooldown চলাকালীন আসা মেসেজও শুধু সাজেশন। মূল notification চলে গেলে (ব্যবহারকারী
  হয়তো নিজেই উত্তর দিয়েছেন) auto-send বাতিল।
- **লোকাল storage:** কথোপকথন, contact profile, style উদাহরণ, log — ফোনে SQLite-এ; API key secure storage-এ।
- **ইন্টারনেট না থাকলে/API error হলে:** মেসেজ queue-তে থাকবে, ব্যবহারকারীকে notification, পরে আবার চেষ্টা;
  জরুরি alarm keyword নিয়মে Claude ছাড়াই বাজবে।

## ৯. Builder-এর হাতে ছাড়া (Left to the builder)

- Flutter state management, folder গঠন, package নির্বাচন (ব্যবহারকারীর আগের project-এর ধরন মাথায় রেখে)।
- Kotlin service থেকে Dart-এ background-এ কীভাবে পৌঁছানো হবে (headless FlutterEngine ইত্যাদি) — spike দিয়ে ঠিক হবে।
- Prompt-এর সঠিক লেখা, কতগুলো style উদাহরণ/কত পুরনো মেসেজ context-এ যাবে।
- UI-এর খুঁটিনাটি নকশা।
- WhatsApp export ফাইলের বিভিন্ন তারিখ-ফরম্যাট সামলানো।
