typedef BloodInfo = ({String group, String name, List<String> facts});

const List<BloodInfo> bloodInfo = [
  (
    group: 'A+',
    name: 'A Positive',
    facts: [
      'A antigens on red blood cells.',
      'Anti-B antibodies in plasma.',
      'Can donate to A+ and AB+ recipients.',
      'Can receive from A+, A-, O+, O- donors.',
      'Common in European and Asian populations.',
    ],
  ),
  (
    group: 'A-',
    name: 'A Negative',
    facts: [
      'A antigens on red blood cells.',
      'Anti-B antibodies in plasma.',
      'Can donate to A+/-, AB+/- recipients.',
      'Can receive from A-, O- donors.',
      'Less common compared to A+.',
    ],
  ),
  (
    group: 'B+',
    name: 'B Positive',
    facts: [
      'B antigens on red blood cells.',
      'Anti-A antibodies in plasma.',
      'Can donate to B+ and AB+ recipients.',
      'Can receive from B+, B-, O+, O- donors.',
      'More common in Asian populations.',
    ],
  ),
  (
    group: 'B-',
    name: 'B Negative',
    facts: [
      'B antigens on red blood cells.',
      'Anti-A antibodies in plasma.',
      'Can donate to B+/-, AB+/- recipients.',
      'Can receive from B-, O- donors.',
      'Less common compared to B+.',
    ],
  ),
  (
    group: 'AB+',
    name: 'AB Positive',
    facts: [
      'A and B antigens on red blood cells.',
      'No anti-A or anti-B antibodies in plasma (universal recipient).',
      'Can donate to AB+ recipients only.',
      'Can receive from all blood groups.',
      'Relatively rare compared to A and B groups.',
    ],
  ),
  (
    group: 'AB-',
    name: 'AB Negative',
    facts: [
      'A and B antigens on red blood cells.',
      'No anti-A or anti-B antibodies in plasma.',
      'Can donate to AB+/- recipients only.',
      'Can receive from AB-, A-, B-, O- donors.',
      'Very rare.',
    ],
  ),
  (
    group: 'O+',
    name: 'O Positive',
    facts: [
      'No A or B antigens on red blood cells.',
      'Anti-A and anti-B antibodies in plasma.',
      'Can donate to A+, B+, AB+, O+ recipients.',
      'Can receive from O+, O- donors.',
      'Most common blood group worldwide.',
    ],
  ),
  (
    group: 'O-',
    name: 'O Negative',
    facts: [
      'No A or B antigens on red blood cells.',
      'Anti-A and anti-B antibodies in plasma.',
      'Can donate to all blood groups (universal donor).',
      'Can receive from O- donors only.',
      'Less common compared to O+.',
    ],
  ),
  (
    group: 'Rh+',
    name: 'Rh Positive',
    facts: [
      'Rh antigen present on red blood cells.',
      'Can donate to Rh+ recipients.',
      'Can receive Rh+ or Rh- blood.',
      'About 85% of the population is Rh+.',
    ],
  ),
  (
    group: 'Rh-',
    name: 'Rh Negative',
    facts: [
      'No Rh antigen present on red blood cells.',
      'Can donate to Rh+ or Rh- recipients.',
      'Can receive Rh- blood only.',
      'About 15% of the population is Rh-.',
    ],
  ),
];
