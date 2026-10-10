import 'secure_embed_web.dart';

/// iPhone, iPad, and iPadOS desktop mode. Chrome on iOS is still WebKit.
bool get isIosWebKitBrowser => usesDirectWebVideoEmbed;
