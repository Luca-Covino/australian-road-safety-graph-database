// Analysis queries answered against the road safety graph.
// Run cypher/import.cypher first to load the data.

// Query 1
// All crashes in WA from 2020-2024 involving articulated trucks with multiple
// fatalities: road user details, LGA, month/year and total fatalities.
MATCH (c:Crash)-[:OCCURRED_AT]->(l:Location),
      (c)-[:KILLED]->(r:RoadUser),
      (c)-[:INVOLVED]->(:ArticulatedTruck)
WHERE l.state = 'WA'
  AND c.year >= 2020 AND c.year <= 2024
  AND c.numberFatalities > 1
RETURN
  c.crashID AS nationalCrashID,
  r.roadUserType AS roadUserType,
  r.age AS age,
  r.gender AS gender,
  l.lga AS lgaName,
  c.month AS crashMonth,
  c.year AS crashYear,
  c.numberFatalities AS totalFatalities
ORDER BY c.year, c.month, l.lga;

// Query 2
// Minimum and maximum age of male/female motorcycle riders killed during the
// Christmas or Easter periods in inner regional Australia.
MATCH (c:Crash)-[:KILLED]->(r:RoadUser),
      (c)-[:OCCURRED_AT]->(l:Location),
      (c)-[:DURING]->(t:TimeContext)
WHERE r.roadUserType = "Motorcycle rider"
  AND r.gender IN ["Male", "Female"]
  AND l.remoteness = "Inner Regional Australia"
  AND (t.isChristmasPeriod = "Yes" OR t.isEasterPeriod = "Yes")
RETURN
  r.gender AS gender,
  min(r.age) AS minAge,
  max(r.age) AS maxAge;

// Query 3
// Young driver (17-25) fatalities on weekends vs weekdays per state in 2024,
// with the average age per state.
MATCH (c:Crash)-[:KILLED]->(r:RoadUser),
      (c)-[:OCCURRED_AT]->(l:Location),
      (c)-[:DURING]->(t:TimeContext)
WHERE c.year = 2024
  AND r.roadUserType = "Driver"
  AND r.ageGroup = "17_to_25"
WITH l.state AS state,
     t.dayOfWeekCategory AS dayType,
     r.age AS age
RETURN
  state,
  count(CASE WHEN dayType = "Weekend" THEN 1 END) AS weekends,
  count(CASE WHEN dayType = "Weekday" THEN 1 END) AS weekdays,
  round(avg(age), 1) AS averageAge
ORDER BY state;

// Query 4
// Multiple-fatality crashes in WA on a Friday categorised as a weekend, where
// the victims included both males and females: SA4, remoteness and road type.
MATCH (c:Crash)-[:OCCURRED_AT]->(l:Location),
      (c)-[:DURING]->(t:TimeContext),
      (c)-[:KILLED]->(r:RoadUser)
WHERE l.state = "WA"
  AND c.dayweek = "Friday"
  AND t.dayOfWeekCategory = "Weekend"
  AND c.numberFatalities > 1
WITH
  c.crashID AS nationalCrashID,
  l.sa4 AS sa4,
  l.remoteness AS remoteness,
  l.roadType AS roadType,
  collect(DISTINCT r.gender) AS victimGenders
WHERE "Male" IN victimGenders AND "Female" IN victimGenders
RETURN
  nationalCrashID,
  sa4,
  remoteness,
  roadType
ORDER BY nationalCrashID;

// Query 5
// Top 5 SA4 regions by fatal crashes during peak hours (07:00-09:00 and
// 16:00-18:00), split into morning and afternoon peaks.
MATCH (c:Crash)-[:OCCURRED_AT]->(l:Location)
WHERE time(c.time) >= time("07:00") AND time(c.time) <= time("09:00")
   OR time(c.time) >= time("16:00") AND time(c.time) <= time("18:00")
WITH
  l.sa4 AS sa4,
  count(CASE WHEN time(c.time) >= time("07:00") AND time(c.time) <= time("09:00") THEN 1 END) AS MorningPeak,
  count(CASE WHEN time(c.time) >= time("16:00") AND time(c.time) <= time("18:00") THEN 1 END) AS AfternoonPeak
WITH sa4, MorningPeak, AfternoonPeak, (MorningPeak + AfternoonPeak) AS total
ORDER BY total DESC
LIMIT 5
RETURN sa4, MorningPeak, AfternoonPeak, total;

// Query 6
// Paths of length 4 between two different LGAs; top 3 ordered alphabetically
// by starting then ending LGA. (Length 3 is impossible in this model since
// LGAs only connect through Crash and shared context nodes.)
MATCH path = (startLoc:Location)-[*4]-(endLoc:Location)
WHERE startLoc.lga <> endLoc.lga
WITH startLoc.lga AS startLGA, endLoc.lga AS endLGA, path
ORDER BY startLGA, endLGA
LIMIT 3
RETURN startLGA, endLGA, path;

// Query 7
// Weekday pedestrian fatalities involving buses or heavy rigid trucks in speed
// zones <40 or >=100, grouped by time of day, age group, vehicle type and
// speed limit.
MATCH (c:Crash)-[:KILLED]->(r:RoadUser),
      (c)-[:DURING]->(t:TimeContext),
      (c)-[:OCCURRED_AT]->(l:Location),
      (c)-[:INVOLVED]->(:Bus)
WHERE r.roadUserType = "Pedestrian"
  AND t.dayOfWeekCategory = "Weekday"
  AND (c.speedLimit < 40 OR c.speedLimit >= 100)
RETURN
  t.timeOfDay AS timeOfDay,
  r.ageGroup AS ageGroup,
  "Bus" AS vehicleType,
  c.speedLimit AS speedLimit,
  count(DISTINCT c) AS crashCount

UNION

MATCH (c:Crash)-[:KILLED]->(r:RoadUser),
      (c)-[:DURING]->(t:TimeContext),
      (c)-[:OCCURRED_AT]->(l:Location),
      (c)-[:INVOLVED]->(:HeavyRigidTruck)
WHERE r.roadUserType = "Pedestrian"
  AND t.dayOfWeekCategory = "Weekday"
  AND (c.speedLimit < 40 OR c.speedLimit >= 100)
RETURN
  t.timeOfDay AS timeOfDay,
  r.ageGroup AS ageGroup,
  "HeavyRigidTruck" AS vehicleType,
  c.speedLimit AS speedLimit,
  count(DISTINCT c) AS crashCount

ORDER BY timeOfDay, ageGroup;

// Query 8
// Most common age groups for motorcyclist fatalities in 100+ km/h speed zones.
MATCH (c:Crash)-[:KILLED]->(r:RoadUser)
WHERE c.speedLimit >= 100
  AND r.roadUserType = "Motorcycle rider"
RETURN
  r.ageGroup AS ageGroup,
  count(*) AS fatalities
ORDER BY fatalities DESC;

// Query 9
// Remoteness areas with the most multiple-fatality crashes where every victim
// was aged 0-16.
MATCH (c:Crash)-[:OCCURRED_AT]->(l:Location),
      (c)-[:DURING]->(t:TimeContext),
      (c)-[:KILLED]->(r:RoadUser)
WHERE c.numberFatalities > 1
WITH
  c.crashID AS nationalCrashID,
  c.numberFatalities AS totalFatalities,
  l.remoteness AS remoteness,
  collect(r.ageGroup) AS victimAgeGroups,
  count(r) AS recordedFatalities
WHERE
  ALL(group IN victimAgeGroups WHERE group = "0_to_16")
  AND recordedFatalities = totalFatalities
WITH
  remoteness,
  count(DISTINCT nationalCrashID) AS totalCrashes,
  sum(totalFatalities) AS totalFatalities
RETURN
  remoteness,
  totalCrashes,
  totalFatalities
ORDER BY totalCrashes DESC;
