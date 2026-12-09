// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'PartPocket';

  @override
  String get appSubtitle => 'Companion for Part-DB';

  @override
  String get onboardingHeadline => 'Connect to your Part-DB';

  @override
  String get onboardingIntro =>
      'Enter the address of your self-hosted Part-DB instance.';

  @override
  String get serverFieldLabel => 'Server address';

  @override
  String get serverFieldHint => 'parts.example.com';

  @override
  String get connectButton => 'Connect';

  @override
  String get checkingServer => 'Checking connection …';

  @override
  String get loginHeadline => 'Sign in';

  @override
  String serverVersion(String version) {
    return 'Part-DB $version';
  }

  @override
  String get changeServer => 'Different server';

  @override
  String get oauthLoginButton => 'Sign in with Part-DB';

  @override
  String get oauthLoginExplanation =>
      'You sign in on your Part-DB login page (including 2FA). The app never sees your password.';

  @override
  String get useApiTokenInstead => 'Use an API token instead';

  @override
  String get useOAuthInstead => 'Back to sign-in with Part-DB';

  @override
  String get oauthNotAvailable =>
      'OAuth sign-in is not enabled on this server. You can sign in with an API token.';

  @override
  String get oauthMisconfigured =>
      'The server reports insecure OAuth addresses. OAuth sign-in is not possible – please use an API token.';

  @override
  String get httpsUpgradeWarning =>
      'Note for admins: the server reports its OAuth addresses with http:// instead of https://. The app uses https:// automatically. This is usually caused by a reverse proxy – set TRUSTED_PROXIES in Part-DB.';

  @override
  String get clientIdTitle => 'Client ID required';

  @override
  String get clientIdExplanation =>
      'This server does not allow automatic app registration. An admin has to create a public client in Part-DB at /tools/oauth_clients and give you its client ID.';

  @override
  String clientIdRedirect(String uri) {
    return 'Redirect URI: $uri';
  }

  @override
  String get clientIdFieldLabel => 'Client ID';

  @override
  String get continueButton => 'Continue';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get apiTokenHeadline => 'Sign in with API token';

  @override
  String get apiTokenFieldLabel => 'API token';

  @override
  String get apiTokenFieldHint => 'tcp_…';

  @override
  String get apiTokenHowTo =>
      'How to create a token: open your user settings in Part-DB and create a new token in the “API tokens” section. Choose at least the “Edit” level so you can change stock.';

  @override
  String get apiTokenInvalidFormat =>
      'This does not look like a Part-DB API token (starts with “tcp_”).';

  @override
  String get scanQrButton => 'Scan QR code';

  @override
  String get pasteButton => 'Paste';

  @override
  String get signInButton => 'Sign in';

  @override
  String get scanTokenTitle => 'Scan token QR code';

  @override
  String get scanTokenHint =>
      'Point the camera at a QR code containing your API token.';

  @override
  String loggedInAs(String user) {
    return 'Signed in as $user';
  }

  @override
  String get loggedIn => 'Signed in';

  @override
  String get serverLabel => 'Server';

  @override
  String get versionLabel => 'Version';

  @override
  String get authMethodLabel => 'Sign-in';

  @override
  String get authMethodOAuth => 'OAuth2 (token is renewed automatically)';

  @override
  String get authMethodApiToken => 'API token';

  @override
  String get logoutButton => 'Sign out';

  @override
  String get logoutConfirmTitle => 'Sign out?';

  @override
  String get logoutConfirmBody =>
      'The credentials will be deleted from this device. To also revoke access on the server, remove the app under “Connected apps” in your Part-DB user settings, or delete the API token.';

  @override
  String get sessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorUrlEmpty => 'Please enter a server address.';

  @override
  String get errorUrlInsecure =>
      'For security reasons only HTTPS connections are supported.';

  @override
  String get errorUrlInvalid => 'This is not a valid server address.';

  @override
  String get errorUnreachable =>
      'Server not reachable. Check the address and your internet connection.';

  @override
  String get errorCertificate =>
      'The server\'s certificate is invalid or not trusted (e.g. expired or self-signed). The connection was refused for security reasons.';

  @override
  String get errorNotPartDb => 'No Part-DB instance was found at this address.';

  @override
  String get errorApiUnavailable =>
      'Part-DB found, but the API is not available. The instance may be too old – please update Part-DB.';

  @override
  String get errorUnauthorized =>
      'Sign-in failed: the token is invalid, expired or has been revoked.';

  @override
  String get errorForbidden =>
      'No permission. Your user needs the API permission in Part-DB (“Miscellaneous → API”), or the token needs a higher level.';

  @override
  String get errorNotFound => 'Not found.';

  @override
  String errorServer(int status) {
    return 'The server reported an error (HTTP $status).';
  }

  @override
  String get errorOAuthConfig =>
      'The server\'s OAuth configuration is insecure or incomplete.';

  @override
  String get errorOAuth => 'Sign-in via Part-DB failed.';

  @override
  String get errorUnknown => 'An unexpected error occurred.';

  @override
  String get showDetails => 'Details';

  @override
  String get navParts => 'Parts';

  @override
  String get navScan => 'Scan';

  @override
  String get navAccount => 'Account';

  @override
  String get searchHint => 'Name, description, MPN, IPN';

  @override
  String get filterCategory => 'Category';

  @override
  String get filterLocation => 'Storage location';

  @override
  String get pickerSearchHint => 'Filter …';

  @override
  String get pickerEmpty => 'No entries';

  @override
  String get clearFilter => 'Remove filter';

  @override
  String get noPartsFound => 'No parts found.';

  @override
  String get retry => 'Retry';

  @override
  String inStock(String amount) {
    return 'In stock: $amount';
  }

  @override
  String get amountUnknown => 'Amount unknown';

  @override
  String belowMinimum(String min) {
    return 'Below minimum stock ($min)';
  }

  @override
  String get sectionStock => 'Stock';

  @override
  String get sectionParameters => 'Parameters';

  @override
  String get sectionAttachments => 'Attachments';

  @override
  String get sectionDetails => 'Details';

  @override
  String get detailCategory => 'Category';

  @override
  String get detailManufacturer => 'Manufacturer';

  @override
  String get detailMpn => 'Manufacturer part number';

  @override
  String get detailIpn => 'IPN';

  @override
  String get detailFootprint => 'Footprint';

  @override
  String get detailTags => 'Tags';

  @override
  String get detailComment => 'Comment';

  @override
  String get noLots =>
      'There is no stock entry for this part yet. For now, create new stock entries in the web interface.';

  @override
  String get noStorageLocation => 'No storage location';

  @override
  String get needsRefill => 'Needs refill';

  @override
  String get withdraw => 'Withdraw';

  @override
  String get add => 'Add';

  @override
  String stockChangeTitleWithdraw(String location) {
    return 'Withdraw – $location';
  }

  @override
  String stockChangeTitleAdd(String location) {
    return 'Add – $location';
  }

  @override
  String stockCurrent(String amount) {
    return 'Current: $amount';
  }

  @override
  String get amountLabel => 'Amount';

  @override
  String get commentLabel => 'Comment (optional)';

  @override
  String stockChanged(String amount) {
    return 'Stock updated: $amount';
  }

  @override
  String get errorStockUnknown =>
      'The amount of this stock entry is marked as “unknown” in Part-DB. Please correct it there first.';

  @override
  String errorStockInsufficient(String amount) {
    return 'Not enough stock (available: $amount).';
  }

  @override
  String get errorStockInvalid => 'Please enter a valid amount greater than 0.';

  @override
  String get errorStockInvalidInteger =>
      'This part is counted in whole pieces.';

  @override
  String get errorStockForbidden =>
      'No permission to change stock. API tokens need at least the “Edit” level; when signing in via Part-DB choose “edit” on the consent screen (sign out and in again if needed).';

  @override
  String get openAttachmentFailed => 'Could not open attachment.';

  @override
  String get privateAttachment => 'Only available in the web interface';

  @override
  String get scanHint =>
      'Point the camera at a Part-DB label (QR code or barcode).';

  @override
  String get manualCodeLabel => 'Enter code manually';

  @override
  String get manualCodeHint => 'e.g. P0042, L0012 or S0003';

  @override
  String get lookUp => 'Look up';

  @override
  String get resolving => 'Looking up …';

  @override
  String unknownBarcode(String code) {
    return 'Unknown code: $code';
  }

  @override
  String get cameraUnavailable =>
      'Camera not available. You can enter the code manually below.';

  @override
  String get torch => 'Torch';

  @override
  String get sectionPurchase => 'Purchase';

  @override
  String get sectionComment => 'Comment';

  @override
  String get openInPartDb => 'Open in Part-DB';

  @override
  String get openManufacturerPage => 'Manufacturer page';

  @override
  String orderNumber(String number) {
    return 'Order no. $number';
  }

  @override
  String get obsolete => 'No longer available';

  @override
  String priceTier(String quantity) {
    return 'from $quantity';
  }

  @override
  String get pricesInclVat => 'Prices incl. VAT';

  @override
  String get pricesExclVat => 'Prices excl. VAT';

  @override
  String get detailGtin => 'GTIN';

  @override
  String get detailMass => 'Weight';

  @override
  String get detailUnit => 'Unit';

  @override
  String get detailMinAmount => 'Minimum stock';

  @override
  String get detailId => 'Part-DB ID';

  @override
  String get detailAdded => 'Created';

  @override
  String get detailModified => 'Last modified';

  @override
  String get detailSource => 'Info source';

  @override
  String get detailStatus => 'Status';

  @override
  String get detailCustomState => 'State';

  @override
  String get statusAnnounced => 'Announced';

  @override
  String get statusActive => 'Active';

  @override
  String get statusNrfnd => 'Not recommended for new designs';

  @override
  String get statusEol => 'End of life';

  @override
  String get statusDiscontinued => 'Discontinued';

  @override
  String get favorite => 'Favorite';

  @override
  String get needsReview => 'Needs review';

  @override
  String lotExpires(String date) {
    return 'Expires $date';
  }

  @override
  String lotExpired(String date) {
    return 'Expired since $date';
  }

  @override
  String lotBarcode(String code) {
    return 'Barcode: $code';
  }

  @override
  String lotStocktake(String date) {
    return 'Last stocktake: $date';
  }

  @override
  String lotOwner(String name) {
    return 'Owner: $name';
  }

  @override
  String sourceUpdated(String date) {
    return 'Updated $date';
  }

  @override
  String get showPartsInCategory => 'All parts in this category';

  @override
  String get showPartsInLocation => 'All parts at this location';

  @override
  String copiedToClipboard(String value) {
    return 'Copied: $value';
  }

  @override
  String get navInventory => 'Inventory';

  @override
  String get inventorySpotTitle => 'Spot check';

  @override
  String get inventorySpotHint =>
      'Lots that were never counted or not counted for the longest time are at the top. Tap to count.';

  @override
  String get inventoryFullStart => 'Start full inventory';

  @override
  String get inventoryFullTitle => 'Full inventory';

  @override
  String inventoryFullSince(String date) {
    return 'Running since $date';
  }

  @override
  String inventoryFullProgress(int counted, int total) {
    return '$counted of $total counted';
  }

  @override
  String get inventoryFullFinish => 'Finish';

  @override
  String get inventoryFinishTitle => 'Finish full inventory?';

  @override
  String inventoryFinishMessage(int open) {
    return '$open lots have not been counted yet. Counts done so far are kept.';
  }

  @override
  String get inventoryFullDone => 'Everything counted 🎉';

  @override
  String get inventoryShowCounted => 'Show counted';

  @override
  String get inventoryAllLocations => 'All locations';

  @override
  String get inventoryEmpty => 'No stock lots found.';

  @override
  String get inventoryNeverCounted => 'Never counted';

  @override
  String inventoryCountedOn(String date) {
    return 'Counted on $date';
  }

  @override
  String get inventoryAmountUnknown => 'Amount unknown';

  @override
  String countExpected(String amount) {
    return 'Part-DB says: $amount';
  }

  @override
  String get countFieldLabel => 'Counted amount';

  @override
  String get countConfirm => 'Correct';

  @override
  String get countCorrect => 'Correct amount';

  @override
  String countDifference(String diff) {
    return 'Difference: $diff';
  }

  @override
  String get countSaved => 'Count saved';

  @override
  String get countInvalid => 'Please enter a valid amount (0 or more).';

  @override
  String get countOpenPart => 'Open part';

  @override
  String get countDefaultComment => 'Inventory';

  @override
  String get navProjects => 'Projects';

  @override
  String get projectsEmpty => 'No projects yet.';

  @override
  String get projectStatusDraft => 'Draft';

  @override
  String get projectStatusPlanning => 'Planning';

  @override
  String get projectStatusInProduction => 'In production';

  @override
  String get projectStatusFinished => 'Finished';

  @override
  String get projectStatusArchived => 'Archived';

  @override
  String get projectBuildCount => 'Build quantity';

  @override
  String projectBomTitle(int count) {
    return 'Bill of materials · $count items';
  }

  @override
  String projectPickedProgress(int picked, int total) {
    return '$picked of $total picked';
  }

  @override
  String projectMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items are short',
      one: '1 item is short',
    );
    return '$_temp0';
  }

  @override
  String get projectAllAvailable => 'Everything in stock';

  @override
  String get projectResetPicked => 'Clear checkmarks';

  @override
  String get projectBomEmpty => 'The bill of materials is empty.';

  @override
  String bomNeeded(String amount) {
    return 'Need $amount';
  }

  @override
  String bomAvailable(String amount) {
    return 'Stock $amount';
  }

  @override
  String get bomNoPart => 'No part linked in Part-DB';

  @override
  String get bomNoStock => 'Out of stock';

  @override
  String get pickChooseLot => 'Withdraw from which lot?';

  @override
  String get pickMarkOnly => 'Just check off';

  @override
  String pickComment(String project, int count) {
    return 'Project: $project ($count×)';
  }

  @override
  String get openPart => 'Open part';

  @override
  String get serversTitle => 'Servers';

  @override
  String get addServer => 'Add server';

  @override
  String get activeServer => 'Active';

  @override
  String switchedServer(String name) {
    return 'Switched to $name';
  }

  @override
  String get removeServer => 'Remove';

  @override
  String removeServerConfirm(String name) {
    return 'Remove $name? Its credentials will be deleted from this device.';
  }

  @override
  String get addServerCancel => 'Cancel and go back';

  @override
  String offlineBanner(String date) {
    return 'Offline – showing saved data from $date';
  }

  @override
  String get shoppingTitle => 'Shopping list';

  @override
  String get shoppingEmpty =>
      'Nothing to order. Parts below their minimum stock and lots marked as “needs refill” in Part-DB appear here.';

  @override
  String shoppingMissing(String missing, String min, String have) {
    return 'Missing $missing · minimum $min · in stock $have';
  }

  @override
  String shoppingRefill(String locations) {
    return 'Refill: $locations';
  }

  @override
  String get shoppingShare => 'Share list';

  @override
  String get shoppingOpenShop => 'Open at supplier';

  @override
  String get projectShareMissing => 'Share missing parts';

  @override
  String projectMissingListTitle(String project, int count) {
    return 'Missing parts for $project ($count×)';
  }

  @override
  String get move => 'Move';

  @override
  String moveTitle(String location) {
    return 'Move – $location';
  }

  @override
  String get moveTarget => 'Target location';

  @override
  String get moveChooseTarget => 'Choose target …';

  @override
  String moveAmountHint(String amount) {
    return 'Whole lot: $amount';
  }

  @override
  String moveDone(String location) {
    return 'Moved to $location';
  }

  @override
  String moveComment(String from, String to) {
    return 'Moved: $from → $to';
  }

  @override
  String get errorMoveSameLocation =>
      'The lot is already there. Please choose another location.';

  @override
  String get errorMoveNoTarget => 'Please choose a target location.';

  @override
  String get moreActions => 'More actions';

  @override
  String get inventoryScan => 'Scan label';

  @override
  String inventoryScanLocation(String location) {
    return 'Showing only $location';
  }

  @override
  String get inventoryScanNoLots => 'This part has no stock lots.';

  @override
  String get inventoryChooseLot => 'Which lot do you want to count?';

  @override
  String get photoAdd => 'Add photo';

  @override
  String get photoChange => 'Change photo';

  @override
  String get photoRemove => 'Remove photo';

  @override
  String get photoCamera => 'Camera';

  @override
  String get photoGallery => 'Photo library';

  @override
  String get photoUnavailable =>
      'Camera or photos are not available. Please allow access in Settings.';

  @override
  String get photoUploaded => 'Photo uploaded';

  @override
  String get photoUploadFailed => 'the photo could not be uploaded';

  @override
  String get errorNoPhotoType =>
      'Part-DB has no attachment type for images. Please create one (file types image/*).';

  @override
  String get newLot => 'New stock lot';

  @override
  String get newLotDescription => 'Description (optional)';

  @override
  String get newLotSave => 'Create lot';

  @override
  String get newLotCreated => 'Lot created';

  @override
  String get errorCreateForbidden =>
      'No permission to create. The API token needs at least the “Edit” level.';

  @override
  String get imageLoadFailed => 'Could not load the image.';

  @override
  String get imageEnlarge => 'Enlarge image';

  @override
  String bookOutButton(int count) {
    return 'Book out picked ($count)';
  }

  @override
  String get bookOutHint =>
      'Checkmark = part is ready. “Book out” then deducts all picked items from the stock in Part-DB – only after you confirm.';

  @override
  String get bookOutTitle => 'Review book-out';

  @override
  String bookOutIntro(String project, int count) {
    return 'These amounts will be deducted for $project ($count×):';
  }

  @override
  String bookOutFrom(String amount, String location) {
    return '$amount from $location';
  }

  @override
  String bookOutSkipped(String available, String needed) {
    return 'Skipped: only $available of $needed in stock';
  }

  @override
  String get bookOutContinue => 'Continue';

  @override
  String get bookOutConfirmTitle => 'Book out now?';

  @override
  String bookOutConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0 will be deducted from the stock in Part-DB. To undo, you have to add the amounts back.';
  }

  @override
  String get bookOutConfirmButton => 'Yes, book out';

  @override
  String get bookOutNothing => 'None of the picked items has enough stock.';

  @override
  String bookOutProgress(int done, int total) {
    return 'Booking out … $done of $total';
  }

  @override
  String bookOutDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items booked out',
      one: '1 item booked out',
    );
    return '$_temp0';
  }

  @override
  String bookOutFailed(String items) {
    return 'Not booked out: $items';
  }

  @override
  String get bomWithdrawn => 'Booked out';

  @override
  String get documentLoading => 'Loading document …';

  @override
  String get documentTooLarge => 'The file is too large to show in the app.';

  @override
  String get documentOpenInBrowser => 'Open in browser';

  @override
  String get documentShare => 'Share or save';

  @override
  String get documentRenderFailed => 'The PDF cannot be displayed.';

  @override
  String projectDocuments(int count) {
    return 'Documents ($count)';
  }

  @override
  String get documentNotViewable =>
      'The app cannot display this file itself. You can share, save or open it in the browser.';

  @override
  String get demoButton => 'Try the demo';

  @override
  String get demoHint =>
      'No server needed, with sample data. Nothing is saved.';

  @override
  String get demoBanner => 'Demo with sample data – changes are not saved.';

  @override
  String get demoEnd => 'End demo';

  @override
  String get chooseLocation => 'Choose location …';

  @override
  String get lotDelete => 'Remove stock entry';

  @override
  String get lotDeleteConfirmTitle => 'Remove empty stock entry?';

  @override
  String lotDeleteConfirmBody(String location) {
    return 'The stock entry in “$location” will be removed from this part. The storage location itself stays in Part-DB and is free again afterwards.';
  }

  @override
  String lotDeleted(String location) {
    return 'Stock entry removed – $location is free again';
  }

  @override
  String errorLotNotEmpty(String amount) {
    return 'The stock entry is no longer empty (now $amount). Nothing was removed.';
  }

  @override
  String get errorLotDeleteForbidden =>
      'No permission to remove the stock entry. Please check the user\'s part permissions or the API token level in Part-DB.';

  @override
  String get lotNowEmptyTitle => 'Stock entry is now empty – remove it?';

  @override
  String get lotKeep => 'Keep';

  @override
  String get pickerExpand => 'Expand';

  @override
  String get pickerCollapse => 'Collapse';

  @override
  String get pickerSelect => 'Select';

  @override
  String pickerChildCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-items',
      one: '1 sub-item',
    );
    return '$_temp0';
  }

  @override
  String get providerImportTitle => 'Create part from supplier data';

  @override
  String get providerSearchHint => 'Part number, name or EAN';

  @override
  String get providerScanTitle => 'Scan bag barcode';

  @override
  String get providerCameraUnavailable =>
      'Camera not available. Please enter the part number manually.';

  @override
  String get providerIntro =>
      'Choose above which suppliers to search. Part-DB searches them and creates the part with description, manufacturer, parameters, datasheets and images. The app itself only talks to your server.';

  @override
  String get providerNoneConfigured =>
      'No supplier is configured on your Part-DB server. You can set one up in Part-DB in the info provider settings.';

  @override
  String get providerSearching => 'Searching suppliers …';

  @override
  String get providerNoResults =>
      'No results. Try the exact manufacturer part number.';

  @override
  String providerSource(String provider, String id) {
    return 'Source: $provider ($id)';
  }

  @override
  String get providerAlreadyExists => 'This part already exists in Part-DB:';

  @override
  String get providerChooseCategory => 'Choose category (required) …';

  @override
  String providerCategoryHint(String category) {
    return 'Supplier category: $category';
  }

  @override
  String get providerCategoryRequired => 'Please choose a category.';

  @override
  String get providerLocationOptional => 'Storage location (optional) …';

  @override
  String get providerCreate => 'Create part';

  @override
  String get providerCreating => 'Creating …';

  @override
  String get providerCreated => 'Part created';

  @override
  String providerCreatedLotFailed(String error) {
    return 'Part created, but the stock entry was not: $error';
  }

  @override
  String get errorProviderForbidden =>
      'No permission. In Part-DB the user needs the permissions “Create parts” and “Create parts from info providers”; API tokens need at least the “Edit” level.';

  @override
  String serverUpdated(String version, String previous) {
    return 'Part-DB was updated to $version (previously $previous).';
  }

  @override
  String get providerSelectAtLeastOne => 'Please select at least one supplier.';

  @override
  String providerSkipped(String providers) {
    return 'Skipped (supplier error): $providers';
  }

  @override
  String providerCreateCategory(String name) {
    return 'Create category “$name”';
  }

  @override
  String get newCategoryTitle => 'New category';

  @override
  String get newCategoryName => 'Name';

  @override
  String get newCategoryLevelsHint =>
      'Separate several levels with “>”, e.g. Resistors > SMD';

  @override
  String get newCategoryParent => 'Parent category';

  @override
  String get newCategoryTopLevel => 'Top level (tap to change)';

  @override
  String get newCategorySave => 'Create';

  @override
  String get errorCategoryForbidden =>
      'No permission to create categories. Please check the user\'s category permissions or the API token level in Part-DB.';

  @override
  String get partDelete => 'Delete part';

  @override
  String get partDeleteConfirmTitle => 'Delete part?';

  @override
  String partDeleteConfirmBody(String name) {
    return '“$name” will be deleted in Part-DB – including stock entries, attachments, parameters and purchase information. Storage locations and categories are kept.';
  }

  @override
  String partDeleteConfirmStock(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'are still $count stock entries',
      one: 'is still 1 stock entry',
    );
    return 'Note: there $_temp0 with a total of $amount.';
  }

  @override
  String partDeleted(String name) {
    return '“$name” deleted';
  }

  @override
  String get errorPartDeleteForbidden =>
      'No permission to delete parts. Please check the user\'s permissions (“Delete parts”) or the API token level in Part-DB.';

  @override
  String get providerDemoHint =>
      'Demo: search for e.g. “LM358”, “1N4148”, “BC547”, “ESP32” or “RC0805” (already exists). Suppliers and results are sample data.';
}
