/**
 * @file    Real Colombo stops, three routes and their timetable.
 * Layer:   Seed data
 */

/**
 * Seed data: real Colombo stops (coordinates from OpenStreetMap) and three sample routes.
 * Opening hours and fees are typical values for demonstration; riders are told to check on site.
 */
const stops = [
  {
    id: 'fort-clock-tower',
    name: 'Old Colombo Lighthouse Clock Tower',
    category: 'heritage',
    lat: 6.9346,
    lng: 79.8428,
    openingHours: 'Viewable from the street at any time',
    entryFee: 'Free (outside view)',
    story:
      'Built in 1857 during British rule, this clock tower in the Fort district also served as a lighthouse for ships ' +
      'approaching Colombo harbour until taller buildings blocked its beam. It is one of the oldest landmarks in the city.',
    tips: ['Best photographed from Chatham Street in the morning light', 'Combine with a walk to the Dutch Hospital'],
  },
  {
    id: 'dutch-hospital',
    name: 'Old Dutch Hospital Precinct',
    category: 'shopping',
    lat: 6.9337,
    lng: 79.8434,
    openingHours: 'Daily 10:00 to 23:00 (shops and restaurants)',
    entryFee: 'Free',
    story:
      'Dating from the Dutch colonial era of the late 1600s, this is believed to be the oldest building in the Fort area. ' +
      'It once treated sailors and officials of the Dutch East India Company and is now a restored courtyard of cafes and boutiques.',
    tips: [
      'Good stop for lunch or a cold drink',
      'Ministry of Crab and other restaurants need bookings in the evening',
    ],
  },
  {
    id: 'red-mosque',
    name: 'Jami Ul-Alfar Mosque (Red Mosque)',
    category: 'heritage',
    lat: 6.9384,
    lng: 79.8516,
    openingHours: 'Visitors usually welcome outside prayer times',
    entryFee: 'Free',
    story:
      'Completed in 1909 in Pettah, the red and white candy-striped mosque was built by the local Muslim community and ' +
      'was once a landmark for sailors arriving in Colombo. Its striking Indo-Islamic design makes it one of the most photographed buildings in the city.',
    tips: ['Dress modestly; shoulders and knees covered', 'Avoid Friday midday prayers'],
  },
  {
    id: 'pettah-market',
    name: 'Pettah Market',
    category: 'market',
    lat: 6.9365,
    lng: 79.8517,
    openingHours: 'Mon to Sat, roughly 08:00 to 19:00',
    entryFee: 'Free',
    story:
      'Pettah is Colombo’s busiest bazaar district, with each street specialising in different goods: spices, fabric, ' +
      'electronics and fresh produce. It has been a trading hub since the colonial era.',
    tips: ['Keep valuables secure in crowds', 'Bargaining is expected at street stalls'],
  },
  {
    id: 'dutch-museum',
    name: 'Dutch Period Museum',
    category: 'museum',
    lat: 6.9369,
    lng: 79.8494,
    openingHours: 'Tue to Sat 09:00 to 17:00',
    entryFee: 'Small ticket fee; higher for foreign visitors',
    story:
      'Housed in a 17th century Dutch mansion on Prince Street, the museum displays furniture, ceramics and documents from ' +
      'the Dutch rule of Sri Lanka (1658 to 1796).',
    tips: ['Allow about 45 minutes', 'Photography rules vary, ask at the desk'],
  },
  {
    id: 'galle-face-green',
    name: 'Galle Face Green',
    category: 'beach',
    lat: 6.9271,
    lng: 79.845,
    openingHours: 'Open all day; liveliest at sunset',
    entryFee: 'Free',
    story:
      'A 5 hectare oceanside promenade first laid out in 1859 by Governor Sir Henry Ward. Families gather here in the ' +
      'evening to fly kites, eat isso wade (prawn fritters) and watch the sun set over the Indian Ocean.',
    tips: ['Try street food from the stalls near the sea', 'Sunset is around 18:00 to 18:30'],
  },
  {
    id: 'lotus-tower',
    name: 'Colombo Lotus Tower',
    category: 'landmark',
    lat: 6.9271,
    lng: 79.8582,
    openingHours: 'Daily, approx. 09:00 to 22:00',
    entryFee: 'Ticketed; foreign visitors pay more than locals',
    story:
      'At about 350 metres, the Lotus Tower is the tallest structure in South Asia. Opened to visitors in 2022, its ' +
      'observation deck gives a 360 degree view of the city, Beira Lake and the coast.',
    tips: ['Go just before sunset for day and night views', 'Expect queues on weekends'],
  },
  {
    id: 'gangaramaya-temple',
    name: 'Gangaramaya Temple',
    category: 'temple',
    lat: 6.9166,
    lng: 79.8563,
    openingHours: 'Daily 06:00 to 22:00',
    entryFee: 'Ticket for foreign visitors; free for worshippers',
    story:
      'One of Colombo’s most important Buddhist temples, founded in the late 19th century by Hikkaduwe Sri Sumangala Thera. ' +
      'Its museum holds an eclectic collection of gifts, statues and vintage cars, and it hosts the Navam Perahera procession each February.',
    tips: ['Remove shoes and hats before entering', 'White or light clothing is respectful'],
  },
  {
    id: 'seema-malaka',
    name: 'Seema Malaka',
    category: 'temple',
    lat: 6.9165,
    lng: 79.8577,
    openingHours: 'Daily 06:00 to 18:00',
    entryFee: 'Usually included with the Gangaramaya ticket',
    story:
      'A meditation and assembly hall floating on Beira Lake, redesigned by renowned Sri Lankan architect Geoffrey Bawa in ' +
      'the 1970s. Rows of Buddha statues line the platforms connected by wooden walkways.',
    tips: ['Beautiful at golden hour', 'Walk from Gangaramaya in about 5 minutes'],
  },
  {
    id: 'viharamahadevi-park',
    name: 'Viharamahadevi Park',
    category: 'park',
    lat: 6.9131,
    lng: 79.8611,
    openingHours: 'Daily 06:00 to 18:00',
    entryFee: 'Free',
    story:
      'Colombo’s oldest and largest public park, originally Victoria Park, renamed after Queen Viharamahadevi. It faces the ' +
      'white domed Town Hall and has a large golden Buddha statue, fountains and shady trees.',
    tips: ['Good place for a break on hot days', 'Fruit bats roost in the trees at dusk'],
  },
  {
    id: 'national-museum',
    name: 'National Museum of Colombo',
    category: 'museum',
    lat: 6.91,
    lng: 79.861,
    openingHours: 'Daily 09:00 to 17:00 (closed public holidays)',
    entryFee: 'Ticketed; foreign visitors pay more than locals',
    story:
      'Established in 1877 by British governor Sir William Henry Gregory, Sri Lanka’s largest museum holds royal regalia ' +
      'of the Kandyan kings, ancient sculptures and masks from across the island.',
    tips: ['Allow at least 90 minutes', 'Don’t miss the throne of the last King of Kandy'],
  },
  {
    id: 'independence-square',
    name: 'Independence Memorial Hall',
    category: 'landmark',
    lat: 6.9043,
    lng: 79.8675,
    openingHours: 'Grounds open daily, roughly 06:00 to 19:00',
    entryFee: 'Free',
    story:
      'Built to commemorate Sri Lanka’s independence from British rule on 4 February 1948. Its design is inspired by the ' +
      'royal audience hall of Kandy, and the surrounding square is popular with joggers and families.',
    tips: ['Arcade Independence Square nearby has cafes and shops', 'Lovely in the early morning'],
  },
];

const routes = [
  {
    id: 'heritage-loop',
    code: 'HL',
    name: 'Fort & Pettah Heritage Loop',
    colour: '#C62828',
    durationMinutes: 90,
    fareLower: 1500,
    fareUpper: 2500,
    active: true,
    description: 'Colonial Fort, the Red Mosque and the bustle of Pettah, finishing at Galle Face Green.',
    stopIds: ['fort-clock-tower', 'dutch-hospital', 'red-mosque', 'pettah-market', 'dutch-museum', 'galle-face-green'],
  },
  {
    id: 'city-temples',
    code: 'CT',
    name: 'City & Temples Explorer',
    colour: '#1565C0',
    durationMinutes: 120,
    fareLower: 2000,
    fareUpper: 3000,
    active: true,
    description: 'Lotus Tower, Gangaramaya and Seema Malaka on Beira Lake, the museum and Independence Square.',
    stopIds: [
      'galle-face-green',
      'lotus-tower',
      'gangaramaya-temple',
      'seema-malaka',
      'viharamahadevi-park',
      'national-museum',
      'independence-square',
    ],
  },
  {
    id: 'sunset-seafront',
    code: 'SS',
    name: 'Sunset Seafront Ride',
    colour: '#EF6C00',
    durationMinutes: 60,
    fareLower: 1200,
    fareUpper: 2000,
    active: true,
    description: 'An evening ride from Independence Square to the seafront to catch the sunset at Galle Face.',
    stopIds: ['independence-square', 'viharamahadevi-park', 'galle-face-green', 'fort-clock-tower'],
  },
];

const ALL_DAYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

const schedules = [
  ...['08:30', '10:30', '13:00', '15:30'].map((t, i) => ({
    id: `hl-${t.replace(':', '')}`,
    routeId: 'heritage-loop',
    departureTime: t,
    days: ALL_DAYS,
    busNumber: `COD-0${(i % 2) + 1}`,
    upperSeats: 30,
    lowerSeats: 24,
  })),
  ...['09:00', '11:30', '14:00', '16:30'].map((t, i) => ({
    id: `ct-${t.replace(':', '')}`,
    routeId: 'city-temples',
    departureTime: t,
    days: ALL_DAYS,
    busNumber: `COD-0${(i % 2) + 3}`,
    upperSeats: 30,
    lowerSeats: 24,
  })),
  {
    id: 'ss-1700',
    routeId: 'sunset-seafront',
    departureTime: '17:00',
    days: ALL_DAYS,
    busNumber: 'COD-05',
    upperSeats: 30,
    lowerSeats: 24,
  },
  {
    id: 'ss-1745',
    routeId: 'sunset-seafront',
    departureTime: '17:45',
    days: ['fri', 'sat', 'sun'],
    busNumber: 'COD-06',
    upperSeats: 30,
    lowerSeats: 24,
  },
];

module.exports = { stops, routes, schedules };
