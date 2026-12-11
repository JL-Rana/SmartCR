/// Department dropdown-এর তালিকা। আপনার বিশ্ববিদ্যালয় অনুযায়ী বদলে নিন।
const List<String> departments = [
  'CSE',
  'SWE',
  'EEE',
  'BBA',
  'English',
  'Economics',
  'Mathematics',
  'Physics',
];

/// কোন role-এর Department ও Season বাধ্যতামূলক।
/// শুধু CR-এ ফিরতে চাইলে এখানে `role == 'CR'` লিখুন।
bool roleNeedsAcademicInfo(String role) {
  return role == 'CR' || role == 'Student';
}