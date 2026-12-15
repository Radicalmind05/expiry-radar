/// name|trial or cycle days|cancel/manage URL (price is entered by the user)
const _raw = '''
Netflix|30|https://netflix.com/cancelplan
Amazon Prime|30|https://amazon.com/mc/pipelines/cancellation
Spotify|30|https://spotify.com/account/subscription/
YouTube Premium|30|https://youtube.com/paid_memberships
Apple TV+|7|https://apps.apple.com/account/subscriptions
iCloud+|30|https://apps.apple.com/account/subscriptions
Google One|30|https://play.google.com/store/account/subscriptions
Play Store app trial|7|https://play.google.com/store/account/subscriptions
ChatGPT Plus|30|https://chatgpt.com
Claude Pro|30|https://claude.ai/settings
Adobe Creative Cloud|7|https://account.adobe.com
LinkedIn Premium|30|https://linkedin.com
JioHotstar|30|https://hotstar.com
SonyLIV|30|https://sonyliv.com
Swiggy One|30|https://swiggy.com
Zomato Gold|30|https://zomato.com
Audible UK|30|https://audible.co.uk
Now TV|7|https://nowtv.com
PureGym UK|30|https://puregym.com
Microsoft 365|30|https://account.microsoft.com/services
Canva Pro|30|https://canva.com
Notion|30|https://notion.so
Coursera Plus|7|https://coursera.org
Duolingo Super|14|https://duolingo.com
Zee5|30|https://zee5.com
Gym membership|365|
Custom trial|7|
''';

final List<({String name, int days, String? url})> services =
    _raw.trim().split('\n').map((l) {
  final p = l.split('|');
  return (name: p[0], days: int.parse(p[1]), url: p[2].isEmpty ? null : p[2]);
}).toList();
