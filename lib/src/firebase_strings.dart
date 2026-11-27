class FirebaseKitStrings {
  final String signInTitle;
  final String signUpTitle;
  final String linkGuestTitle;
  final String emailLabel;
  final String passwordLabel;
  final String signInButton;
  final String createAccountButton;
  final String linkGuestButton;
  final String continueAsGuestButton;
  final String switchToSignUpLabel;
  final String switchToSignInLabel;
  final String guestSessionLabel;
  final String safeOfflineBanner;
  final String signOutButton;
  final String deleteAccountButton;
  final String deleteDialogTitle;
  final String deleteDialogBody;
  final String confirmDeleteButton;
  final String cancelLabel;
  final String accountDeletedToast;

  const FirebaseKitStrings({
    this.signInTitle = 'Sign in with Firebase',
    this.signUpTitle = 'Create Cloud Account',
    this.linkGuestTitle = 'Save Guest Data to Email Account',
    this.emailLabel = 'Email address',
    this.passwordLabel = 'Password (min 6 chars)',
    this.signInButton = 'Sign In',
    this.createAccountButton = 'Create Account',
    this.linkGuestButton = 'Link & Keep My Data',
    this.continueAsGuestButton = 'Continue as Guest',
    this.switchToSignUpLabel = 'Need an account? Sign up',
    this.switchToSignInLabel = 'Have an account? Sign in',
    this.guestSessionLabel = 'Guest Account (Data not linked to email yet)',
    this.safeOfflineBanner =
        'Firebase config not detected — running safely in local offline mode.',
    this.signOutButton = 'Sign Out',
    this.deleteAccountButton = 'Delete Account & Cloud Data',
    this.deleteDialogTitle = 'Delete Firebase account & cloud data?',
    this.deleteDialogBody =
        'This permanently deletes your cloud documents, login account, and local session.',
    this.confirmDeleteButton = 'Delete Everything',
    this.cancelLabel = 'Cancel',
    this.accountDeletedToast = 'Firebase account and cloud data erased.',
  });

  const FirebaseKitStrings.bn({
    this.signInTitle = 'ক্লাউড অ্যাকাউন্টে সাইন ইন করুন',
    this.signUpTitle = 'নতুন ক্লাউড অ্যাকাউন্ট খুলুন',
    this.linkGuestTitle = 'গেস্ট ডেটা ইমেইল অ্যাকাউন্টে সেভ করুন',
    this.emailLabel = 'ইমেইল ঠিকানা',
    this.passwordLabel = 'পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)',
    this.signInButton = 'সাইন ইন',
    this.createAccountButton = 'অ্যাকাউন্ট খুলুন',
    this.linkGuestButton = 'অ্যাকাউন্ট যুক্ত করে ডেটা রাখুন',
    this.continueAsGuestButton = 'গেস্ট হিসেবে চালান',
    this.switchToSignUpLabel = 'নতুন ইউজার? অ্যাকাউন্ট খুলুন',
    this.switchToSignInLabel = 'আগে থেকেই অ্যাকাউন্ট আছে? সাইন ইন করুন',
    this.guestSessionLabel = 'গেস্ট অ্যাকাউন্ট (এখনো ইমেইল যুক্ত করা হয়নি)',
    this.safeOfflineBanner =
        'Firebase কনফিগার করা নেই — অ্যাপটি নিরাপদে অফলাইন মোডে চলছে।',
    this.signOutButton = 'সাইন আউট',
    this.deleteAccountButton = 'অ্যাকাউন্ট ও ক্লাউড ডেটা মুছুন',
    this.deleteDialogTitle = 'অ্যাকাউন্ট ও ক্লাউড ডেটা মুছে ফেলবেন?',
    this.deleteDialogBody =
        'এতে ক্লাউডে থাকা আপনার সব তথ্য ও লগইন অ্যাকাউন্ট চিরতরে মুছে যাবে।',
    this.confirmDeleteButton = 'সব মুছে দিন',
    this.cancelLabel = 'বাতিল',
    this.accountDeletedToast = 'অ্যাকাউন্ট ও ক্লাউড ডেটা মুছে ফেলা হয়েছে।',
  });
}
