import 'package:flutter/material.dart';
import 'package:elibra_app/core/l10n/locale_controller.dart';

/// App UI strings — English / Khmer.
class S {
  S._(this._km);
  final bool _km;

  static S of(BuildContext context) {
    return S._(LocaleScope.of(context).isKhmer);
  }

  String _t(String en, String km) => _km ? km : en;

  // ── Common ──────────────────────────────────────────────
  String get appName => _t('E-Libra', 'អ៊ី-លីប្រា');
  String get cancel => _t('Cancel', 'បោះបង់');
  String get retry => _t('Retry', 'ព្យាយាមម្តងទៀត');
  String get loading => _t('Loading…', 'កំពុងផ្ទុក…');
  String get seeAll => _t('See all', 'មើលទាំងអស់');
  String get swipe => _t('Swipe →', 'អូស →');
  String get goBack => _t('Go back', 'ត្រឡប់ក្រោយ');
  String get search => _t('Search', 'ស្វែងរក');
  String get all => _t('All', 'ទាំងអស់');
  String get free => _t('Free', 'ឥតគិតថ្លៃ');
  String get sale => _t('Sale', 'បញ្ចុះតម្លៃ');
  String get owned => _t('Owned', 'បានទិញ');
  String get subscribed => _t('Subscribed', 'បានជាវ');
  String get save => _t('Save', 'រក្សាទុក');
  String get close => _t('Close', 'បិទ');
  String get confirm => _t('Confirm', 'បញ្ជាក់');
  String get skip => _t('Skip', 'រំលង');
  String get errorGeneric =>
      _t('Something went wrong. Try again.', 'មានបញ្ហា។ សូមព្យាយាមម្តងទៀត។');

  // ── Language / theme ────────────────────────────────────
  String get language => _t('Language', 'ភាសា');
  String get english => _t('English', 'អង់គ្លេស');
  String get khmer => _t('Khmer', 'ខ្មែរ');
  String get darkMode => _t('Dark mode', 'របៀបងងឹត');
  String get themeAndMode => _t('Theme & dark mode', 'ផ្ទៃរចនា និងរបៀបងងឹត');
  String get darkModeSubtitle =>
      _t('Dim surfaces for night reading', 'ផ្ទៃងងឹតសម្រាប់អានពេលយប់');
  String get midnightAlwaysDark =>
      _t('Midnight is always dark', 'Midnight តែងតែងងឹត');

  // ── Auth ────────────────────────────────────────────────
  String get welcome => _t('Welcome', 'សូមស្វាគមន៍');
  String get signInSubtitle => _t(
    'Sign in to discover books and authors.',
    'ចូលគណនីដើម្បីរកសៀវភៅ និងអ្នកនិពន្ធ។',
  );
  String get tagline => _t(
    'Your digital library, anywhere.',
    'បណ្ណាល័យឌីជីថលរបស់អ្នក គ្រប់ទីកន្លែង។',
  );
  String get email => _t('Email', 'អ៊ីមែល');
  String get password => _t('Password', 'ពាក្យសម្ងាត់');
  String get signIn => _t('Sign in', 'ចូល');
  String get signingIn => _t('Signing in…', 'កំពុងចូល…');
  String get continueGoogle => _t('Continue with Google', 'បន្តជាមួយ Google');
  String get continueGuest => _t('Continue as guest', 'បន្តជាភ្ញៀវ');
  String get forgotPassword => _t('Forgot password?', 'ភ្លេចពាក្យសម្ងាត់?');
  String get newHere => _t('New here? ', 'ថ្មីនៅទីនេះ? ');
  String get createAccount => _t('Create account', 'បង្កើតគណនី');
  String get register => _t('Register', 'ចុះឈ្មោះ');
  String get name => _t('Name', 'ឈ្មោះ');
  String get confirmPassword => _t('Confirm password', 'បញ្ជាក់ពាក្យសម្ងាត់');
  String get emailPasswordRequired =>
      _t('Email and password are required', 'ត្រូវការអ៊ីមែល និងពាក្យសម្ងាត់');
  String get goToLogin => _t('Go to login', 'ទៅទំព័រចូល');
  String get signInToRead =>
      _t('Sign in to read this book', 'ចូលគណនីដើម្បីអានសៀវភៅនេះ');
  String get signInToContinue =>
      _t('Please sign in to continue', 'សូមចូលគណនីដើម្បីបន្ត');
  String get createLibraryAccount =>
      _t('Create your library account.', 'បង្កើតគណនីបណ្ណាល័យរបស់អ្នក។');
  String get signUp => _t('Sign up', 'ចុះឈ្មោះ');
  String get joinAsReader => _t(
    'Join as a reader and start exploring.',
    'ចូលរួមជាអ្នកអាន ហើយចាប់ផ្តើមរុករក។',
  );
  String get alreadyHaveAccount =>
      _t('Already have an account? ', 'មានគណនីរួចហើយ? ');
  String get creatingAccount => _t('Creating account…', 'កំពុងបង្កើតគណនី…');
  String get nameRequired => _t('Name is required', 'ត្រូវការឈ្មោះ');
  String get emailRequired => _t('Email is required', 'ត្រូវការអ៊ីមែល');
  String get emailInvalid =>
      _t('Enter a valid email address', 'បញ្ចូលអ៊ីមែលត្រឹមត្រូវ');
  String get passwordRequired =>
      _t('Password is required', 'ត្រូវការពាក្យសម្ងាត់');
  String get passwordMinLength => _t(
    'Password must be at least 8 characters',
    'ពាក្យសម្ងាត់ត្រូវមានយ៉ាងហោចណាស់ ៨ តួ',
  );
  String get confirmPasswordRequired =>
      _t('Please confirm your password', 'សូមបញ្ជាក់ពាក្យសម្ងាត់');
  String get passwordsDoNotMatch =>
      _t('Passwords do not match', 'ពាក្យសម្ងាត់មិនត្រូវគ្នា');
  String get resetLinkSent => _t(
    'Reset link sent to your email',
    'បានផ្ញើតំណកំណត់ឡើងវិញទៅអ៊ីមែលរបស់អ្នក',
  );
  String get signingInGoogle =>
      _t('Signing in with Google…', 'កំពុងចូលជាមួយ Google…');
  String get googleShort => _t('Google…', 'Google…');
  String get googleSignInFailed => _t(
    'Google sign-in cancelled or failed.',
    'ការចូល Google ត្រូវបានបោះបង់ ឬបរាជ័យ។',
  );

  // ── Nav ─────────────────────────────────────────────────
  String get navHome => _t('Home', 'ទំព័រដើម');
  String get navExplore => _t('Explore', 'រុករក');
  String get navLibrary => _t('Library', 'បណ្ណាល័យ');
  String get navProfile => _t('Profile', 'ប្រវត្តិរូប');

  // ── Home ────────────────────────────────────────────────
  String get goodMorning => _t('Good morning', 'អរុណសួស្តី');
  String get goodAfternoon => _t('Good afternoon', 'ទិវាសួស្តី');
  String get goodEvening => _t('Good evening', 'សាយ័ណ្ហសួស្តី');
  String get discoverNext =>
      _t('Discover your next read', 'ស្វែងរកសៀវភៅបន្ទាប់របស់អ្នក');
  String get browseCategories => _t('Browse categories', 'រុករកតាមប្រភេទ');
  String get topSelling => _t('Top selling', 'លក់ដាច់បំផុត');
  String get recommended => _t('Recommended', 'ណែនាំ');
  String get popularBooks => _t('Popular books', 'សៀវភៅពេញនិយម');
  String get picks => _t('picks', 'ជ្រើសរើស');
  String get featuredAuthor => _t('Featured Author', 'អ្នកនិពន្ធពិសេស');
  String get authorsForYou => _t('Authors for you', 'អ្នកនិពន្ធសម្រាប់អ្នក');
  String get searchHint =>
      _t('Search books, authors…', 'ស្វែងរកសៀវភៅ អ្នកនិពន្ធ…');
  String get couldNotLoadCatalog =>
      _t('Could not load catalog', 'មិនអាចផ្ទុកកាតាឡុកបាន');
  String get promotion => _t('Promotion', 'ប្រូម៉ូសិន');
  String get specialOffer => _t('Special offer', 'ការផ្តល់ជូនពិសេស');
  String get featuredDeals =>
      _t('Featured deals for you', 'ការផ្តល់ជូនពិសេសសម្រាប់អ្នក');
  String get viewOffer => _t('View offer', 'មើលការផ្តល់ជូន');
  String get tapToOpen => _t('Tap to open', 'ចុចដើម្បីបើក');
  String get opensBookPage => _t('Opens the book page', 'បើកទំព័រសៀវភៅ');
  String get limitedOffer => _t('Limited offer', 'ការផ្តល់ជូនមានកំណត់');
  String get off => _t('off', 'បញ្ចុះ');
  String get hotDealsForYou =>
      _t('Hot deals for you!', 'ការផ្តល់ជូនពិសេសសម្រាប់អ្នក!');
  String get promoHeadline => _t('Unlock more books!', 'ដោះសោសៀវភៅបន្ថែម!');
  String promoBodyFor(String title, String price) => _km
      ? 'ទិញ “$title” ក្នុងតម្លៃ $price — រក្សាទុកទៅបណ្ណាល័យរបស់អ្នក។'
      : 'Grab “$title” for $price — add it to your library today.';
  String get promoBodySubscribe => _t(
    'Subscribe to unlock the full catalog — smarter reading, more savings.',
    'ជាវដើម្បីដោះសោកាតាឡុកទាំងមូល — អានកាន់តែច្រើន សន្សំបានច្រើន។',
  );
  String expiresOn(String date) => _km ? 'ផុតកំណត់៖ $date' : 'Expires: $date';
  String get couponCode => _t('Coupon Code', 'កូដគូប៉ុង');
  String get couponCopied => _t('Coupon copied', 'បានចម្លងកូដគូប៉ុង');
  String get subscribeNow => _t('Subscribe Now!', 'ជាវឥឡូវ!');
  String get tapToOpenPromo =>
      _t('Tap to view this promotion', 'ចុចដើម្បីមើលប្រូម៉ូសិន');
  String get exploreCategories => _t('Explore categories', 'រុករកប្រភេទ');

  // ── Intro ───────────────────────────────────────────────
  String get introTitle => _t('Meet your reading buddy', 'ជួបមិត្តអានរបស់អ្នក');
  String get introSubtitle => _t(
    'A curious little frog is opening your library and keeping your next book ready.',
    'កង្កែបតូចចង់ដឹងចង់ឃើញកំពុងបើកបណ្ណាល័យរបស់អ្នក ហើយរៀបចំសៀវភៅបន្ទាប់។',
  );
  String get introLoadingTitle =>
      _t('Opening the story circle', 'កំពុងបើករង្វង់រឿង');
  String get introLoadingSubtitle => _t(
    'Preparing books, authors, and your reading space.',
    'កំពុងរៀបចំសៀវភៅ អ្នកនិពន្ធ និងកន្លែងអានរបស់អ្នក។',
  );

  // ── Explore / books ─────────────────────────────────────
  String get explore => _t('Explore', 'រុករក');
  String get booksInCatalog => _t('books in catalog', 'សៀវភៅក្នុងកាតាឡុក');
  String get swipeShelves =>
      _t('Swipe shelves · tap a cover', 'អូសធ្នើ · ចុចគម្រប');
  String get allBooks => _t('All books', 'សៀវភៅទាំងអស់');
  String get titles => _t('titles', 'ចំណងជើង');
  String get noBooksInCategory =>
      _t('No books in this category yet.', 'មិនទាន់មានសៀវភៅក្នុងប្រភេទនេះ។');
  String get couldNotLoadBooks =>
      _t('Could not load books', 'មិនអាចផ្ទុកសៀវភៅបាន');
  String get topReads => _t('Top reads', 'អានច្រើនបំផុត');
  String get fromLibraryCatalog =>
      _t('From the library catalog', 'ពីកាតាឡុកបណ្ណាល័យ');
  String get moreTitles =>
      _t('More titles to explore', 'ចំណងជើងបន្ថែមដើម្បីរុករក');
  String get hot => _t('Hot', 'ពេញនិយម');

  // ── Library ─────────────────────────────────────────────
  String get myLibrary => _t('My Library', 'បណ្ណាល័យរបស់ខ្ញុំ');
  String get booksYouBuy =>
      _t('Books you buy appear here', 'សៀវភៅដែលអ្នកទិញនឹងបង្ហាញនៅទីនេះ');
  String purchasedCount(int n) =>
      _km ? '$n សៀវភៅបានទិញ' : '$n purchased ${n == 1 ? 'book' : 'books'}';
  String get loadingPurchases => _t('Loading purchases…', 'កំពុងផ្ទុកការទិញ…');
  String get couldNotLoadPurchases => _t(
    'Could not load purchases. Pull to refresh.',
    'មិនអាចផ្ទុកការទិញបាន។ ទាញដើម្បីផ្ទុកឡើងវិញ។',
  );
  String get noPurchasedYet => _t(
    'No purchased books yet. Buy a title from book details and it will show up here.',
    'មិនទាន់មានសៀវភៅបានទិញ។ ទិញពីទំព័រសៀវភៅ នោះនឹងបង្ហាញនៅទីនេះ។',
  );
  String get purchased => _t('Purchased', 'បានទិញ');
  String get yourBooks => _t('Your books', 'សៀវភៅរបស់អ្នក');
  String get subscriptionActive => _t(
    'Subscription active · all titles unlocked',
    'ការជាវសកម្ម · សៀវភៅទាំងអស់បានដោះសោ',
  );

  // ── Playlists ───────────────────────────────────────────
  String get playlists => _t('Playlists', 'បញ្ជីចាក់');
  String get likedBooks => _t('Liked books', 'សៀវភៅដែលចូលចិត្ត');
  String get addToPlaylist => _t('Add to playlist', 'បន្ថែមទៅបញ្ជី');
  String get newPlaylist => _t('New playlist', 'បញ្ជីថ្មី');
  String get create => _t('Create', 'បង្កើត');
  String get playlistNameHint => _t('Playlist name', 'ឈ្មោះបញ្ជី');
  String get noPlaylistsYet => _t(
    'No playlists yet. Create one below.',
    'មិនទាន់មានបញ្ជី។ បង្កើតខាងក្រោម។',
  );
  String get playlistEmpty => _t(
    'This playlist is empty. Add books from a book page.',
    'បញ្ជីនេះទទេ។ បន្ថែមសៀវភៅពីទំព័រសៀវភៅ។',
  );
  String get noLikedBooksYet => _t(
    'No liked books yet. Tap the heart on a book to save it here.',
    'មិនទាន់មានសៀវភៅចូលចិត្ត។ ចុចបេះដូងលើសៀវភៅដើម្បីរក្សាទុក។',
  );
  String get renamePlaylist => _t('Rename playlist', 'ប្តូរឈ្មោះបញ្ជី');
  String get deletePlaylist => _t('Delete playlist', 'លុបបញ្ជី');
  String deletePlaylistConfirm(String name) => _km
      ? 'លុប “$name”? សៀវភៅនឹងមិនត្រូវបានលុបទេ។'
      : 'Delete “$name”? Books themselves won’t be removed.';
  String get delete => _t('Delete', 'លុប');
  String get playlistNotFound => _t('Playlist not found', 'រកមិនឃើញបញ្ជី');
  String get removeFromPlaylist => _t('Remove from playlist', 'ដកចេញពីបញ្ជី');
  String addedToPlaylist(String name) =>
      _km ? 'បានបន្ថែមទៅ “$name”' : 'Added to “$name”';
  String removedFromPlaylist(String name) =>
      _km ? 'បានដកចេញពី “$name”' : 'Removed from “$name”';
  String booksCountLabel(int count) =>
      _km ? '$count សៀវភៅ' : (count == 1 ? '1 book' : '$count books');
  String get comments => _t('Comments', 'មតិ');
  String get shareThoughts =>
      _t('Share your thoughts…', 'ចែករំលែកគំនិតរបស់អ្នក…');
  String get noCommentsYet =>
      _t('No comments yet. Be the first.', 'មិនទាន់មានមតិ។ ជាអ្នកដំបូង។');
  String get commentPosted => _t('Comment posted', 'បានផ្ញើមតិ');
  String get couldNotPostComment =>
      _t('Could not post comment', 'មិនអាចផ្ញើមតិបាន');
  String get like => _t('Like', 'ចូលចិត្ត');

  // ── Profile ─────────────────────────────────────────────
  String get profile => _t('Profile', 'ប្រវត្តិរូប');
  String get profileDetails => _t('Profile details', 'ព័ត៌មានប្រវត្តិរូប');
  String get viewAccountInfo => _t('View account info', 'មើលព័ត៌មានគណនី');
  String get notifications => _t('Notifications', 'ការជូនដំណឹង');
  String get supportChat => _t('Support chat', 'ជជែកជាមួយជំនួយ');
  String get messageAdmin =>
      _t('Message E-Libra admin', 'ផ្ញើសារទៅអ្នកគ្រប់គ្រង');
  String get subscribe => _t('Subscribe', 'ជាវ');
  String get unlockAllTitles => _t('Unlock all titles', 'ដោះសោសៀវភៅទាំងអស់');
  String get unlimitedReading =>
      _t('Unlimited reading unlocked', 'អានគ្មានដែនកំណត់');
  String get signOut => _t('Sign out', 'ចេញ');
  String get signingOut => _t('Signing out…', 'កំពុងចេញ…');
  String get signedOut => _t('Signed out', 'បានចេញ');
  String get yourCollection => _t('Your collection', 'បណ្តុំរបស់អ្នក');
  String get noPurchasesYet => _t(
    'No purchases yet. Buy a book or subscribe from any detail page.',
    'មិនទាន់មានការទិញ។ ទិញសៀវភៅ ឬជាវពីទំព័រលម្អិត។',
  );
  String get startingSubscription =>
      _t('Starting subscription…', 'កំពុងចាប់ផ្តើមការជាវ…');
  String get subscriptionActiveShort =>
      _t('Subscription active', 'ការជាវសកម្ម');
  String get completeCheckout => _t(
    'Complete checkout to activate subscription',
    'បញ្ចប់ការទូទាត់ដើម្បីបើកការជាវ',
  );
  String get subscribeFailed => _t('Subscribe failed', 'ការជាវបរាជ័យ');
  String get signInToSubscribe =>
      _t('Sign in to subscribe', 'ចូលគណនីដើម្បីជាវ');
  String get signInToViewProfile =>
      _t('Sign in to view your profile', 'ចូលគណនីដើម្បីមើលប្រវត្តិរូប');
  String get loadingProfile => _t('Loading profile…', 'កំពុងផ្ទុកប្រវត្តិរូប…');
  String get profileUpdated =>
      _t('Profile updated', 'បានធ្វើបច្ចុប្បន្នភាពប្រវត្តិរូប');
  String get guest => _t('Guest', 'ភ្ញៀវ');
  String get notSignedIn => _t('Not signed in', 'មិនទាន់ចូលគណនី');
  String get theme => _t('Theme', 'ផ្ទៃរចនា');
  String get resumeReading => _t('Resume reading', 'បន្តអាន');
  String get purchasedAndUnlocked =>
      _t('Purchased & unlocked', 'បានទិញ និងដោះសោ');
  String get refresh => _t('Refresh', 'ផ្ទុកឡើងវិញ');

  // ── Book detail / buy ───────────────────────────────────
  String get buyThisBook => _t('Buy this book', 'ទិញសៀវភៅនេះ');
  String get getThisBook => _t('Get this book', 'ទទួលសៀវភៅនេះ');
  String get getFree => _t('Get free', 'ទទួលឥតគិតថ្លៃ');
  String get pay => _t('Pay', 'បង់ប្រាក់');
  String get paymentMethod => _t('Payment method', 'វិធីទូទាត់');
  String get creditCard => _t('Credit card', 'កាតឥណទាន');
  String get khqr => _t('KHQR', 'KHQR');
  String get scanKhqr => _t('Scan KHQR', 'ស្កេន KHQR');
  String get cardPaySubtitle => _t('Visa, Mastercard', 'Visa, Mastercard');
  String get khqrPaySubtitle =>
      _t('Scan with your banking app', 'ស្កេនជាមួយកម្មវិធីធនាគារ');
  String get waitingPayment =>
      _t('Waiting for payment…', 'កំពុងរង់ចាំការទូទាត់…');
  String get processing => _t('Processing…', 'កំពុងដំណើរការ…');
  String get unlocking => _t('Unlocking…', 'កំពុងដោះសោ…');
  String get addedToLibrary => _t(
    'Added to your library. Happy reading!',
    'បានបន្ថែមទៅបណ្ណាល័យ។ រីករាយនឹងការអាន!',
  );
  String get alreadyInLibrary =>
      _t('Already in your library.', 'មានរួចហើយក្នុងបណ្ណាល័យ។');
  String get purchaseFailed =>
      _t('Purchase failed. Try again.', 'ការទិញបរាជ័យ។ សូមព្យាយាមម្តងទៀត។');
  String get readNow => _t('Read now', 'អានឥឡូវ');
  String get saveOffline => _t('Save offline', 'រក្សាទុកអានក្រៅបណ្ដាញ');
  String get savedOffline => _t('Saved for offline reading', 'បានរក្សាទុកសម្រាប់អានក្រៅបណ្ដាញ');
  String get savingOffline => _t('Saving offline…', 'កំពុងរក្សាទុកក្រៅបណ្ដាញ…');
  String get offlineReady => _t('Offline ready', 'អានក្រៅបណ្ដាញបាន');
  String get offlineSaveFailed =>
      _t('Could not save offline. Try again.', 'មិនអាចរក្សាទុកក្រៅបណ្ដាញបាន។ សូមព្យាយាមម្តងទៀត។');
  String get startReadingQuestion =>
      _t('This book is unlocked. What would you like to do?', 'សៀវភៅនេះបានដោះសោ។ តើអ្នកចង់ធ្វើអ្វី?');
  String get stayHere => _t('Stay here', 'នៅទីនេះ');
  String continuePage(int page) =>
      _km ? 'បន្ត · ទំព័រ $page' : 'Continue · page $page';
  String get readTrial => _t('Read trial', 'អានសាកល្បង');
  String get subscribeElibra => _t('Subscribe to E-Libra', 'ជាវ E-Libra');
  String get loadingPaymentOptions =>
      _t('Loading payment options…', 'កំពុងផ្ទុកជម្រើសទូទាត់…');
  String get couldNotLoadPayment =>
      _t('Could not load payment options', 'មិនអាចផ្ទុកជម្រើសទូទាត់បាន');
  String get subscribeOrBuy =>
      _t('Subscribe or buy to read this book', 'ជាវ ឬទិញដើម្បីអានសៀវភៅនេះ');
  String get bookNotFound => _t('Book not found', 'រកមិនឃើញសៀវភៅ');

  // ── Reader ──────────────────────────────────────────────
  String get openingBook => _t('Opening book…', 'កំពុងបើកសៀវភៅ…');
  String get preparingPdf =>
      _t('Preparing pages from PDF', 'កំពុងរៀបចំទំព័រពី PDF');
  String get loadingMorePages =>
      _t('Loading more pages…', 'កំពុងផ្ទុកទំព័របន្ថែម…');

  // ── Notifications / chat ────────────────────────────────
  String get readAll => _t('Read all', 'អានទាំងអស់');
  String get noNotifications =>
      _t('No notifications yet', 'មិនទាន់មានការជូនដំណឹង');
  String get markedAllRead => _t('Marked all as read', 'បានសម្គាល់ថាអានហើយ');
  String get signInNotifications =>
      _t('Sign in to view notifications', 'ចូលគណនីដើម្បីមើលការជូនដំណឹង');
  String get support => _t('Support', 'ជំនួយ');
  String get chatWithAdmin =>
      _t('Chat with E-Libra admin', 'ជជែកជាមួយអ្នកគ្រប់គ្រង');
  String get writeMessage => _t('Write a message…', 'សរសេរសារ…');
  String get signInToChat =>
      _t('Sign in to chat with support', 'ចូលគណនីដើម្បីជជែក');
  String get couldNotLoadChat =>
      _t('Could not load chat', 'មិនអាចផ្ទុកការជជែកបាន');
  String get failedToSend => _t('Failed to send', 'ផ្ញើមិនបាន');

  // ── Authors ─────────────────────────────────────────────
  String get author => _t('Author', 'អ្នកនិពន្ធ');
  String get authors => _t('Authors', 'អ្នកនិពន្ធ');
  String get achievements => _t('Achievements', 'សមិទ្ធិផល');
  String get titlesSection => _t('Titles', 'ចំណងជើង');
  String get authorNotFound => _t('Author not found', 'រកមិនឃើញអ្នកនិពន្ធ');
  String get noBooksFromAuthor =>
      _t('No books from this author yet.', 'មិនទាន់មានសៀវភៅពីអ្នកនិពន្ធនេះ។');
  String get books => _t('books', 'សៀវភៅ');

  String greeting(int hour) {
    if (hour < 12) return goodMorning;
    if (hour < 17) return goodAfternoon;
    return goodEvening;
  }
}

extension StringsX on BuildContext {
  S get s => S.of(this);
}
