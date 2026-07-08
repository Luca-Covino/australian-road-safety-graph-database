// Import statements for loading the graph into Neo4j.
// Copy the CSVs from data/neo4j/ into your database's import folder first.

// ---- NODES ----

// crashes.csv -> :Crash
LOAD CSV WITH HEADERS FROM 'file:///crashes.csv' AS row
CREATE (:Crash {
    id: toInteger(row.id),
    crashID: row.crashID,
    year: toInteger(row.year),
    month: toInteger(row.month),
    dayweek: row.dayweek,
    time: row.time,
    crashType: row.crashType,
    numberFatalities: toInteger(row.numberFatalities),
    speedLimit: toInteger(row.speedLimit)
});

// locations.csv -> :Location
LOAD CSV WITH HEADERS FROM 'file:///locations.csv' AS row
CREATE (:Location {
    locationID: toInteger(row.locationID),
    lga: row.lga,
    sa4: row.sa4,
    remoteness: row.remoteness,
    roadType: row.roadType,
    state: row.state
});

// road_users.csv -> :RoadUser
LOAD CSV WITH HEADERS FROM 'file:///road_users.csv' AS row
CREATE (:RoadUser {
    roadUserID: toInteger(row.roadUserID),
    roadUserType: row.roadUserType,
    gender: row.gender,
    age: toInteger(row.age),
    ageGroup: row.ageGroup
});

// time_contexts.csv -> :TimeContext
LOAD CSV WITH HEADERS FROM 'file:///time_contexts.csv' AS row
CREATE (:TimeContext {
    timeContextID: toInteger(row.timeContextID),
    timeOfDay: row.timeOfDay,
    dayOfWeekCategory: row.dayOfWeekCategory,
    dayweek: row.dayweek,
    isChristmasPeriod: row.isChristmasPeriod,
    isEasterPeriod: row.isEasterPeriod
});

// Vehicle type nodes
LOAD CSV WITH HEADERS FROM 'file:///bus.csv' AS row
CREATE (:Bus {
    vehicleID: toInteger(row.vehicleID)
});

LOAD CSV WITH HEADERS FROM 'file:///rigid_truck.csv' AS row
CREATE (:HeavyRigidTruck {
    vehicleID: toInteger(row.vehicleID)
});

LOAD CSV WITH HEADERS FROM 'file:///articulated_truck.csv' AS row
CREATE (:ArticulatedTruck {
    vehicleID: toInteger(row.vehicleID)
});

// ---- RELATIONSHIPS ----

// rel_occuredat_crash_location.csv -> [:OCCURRED_AT]
LOAD CSV WITH HEADERS FROM 'file:///rel_occuredat_crash_location.csv' AS row
MATCH (c:Crash {id: toInteger(row.crashID)}),
      (l:Location {locationID: toInteger(row.locationID)})
CREATE (c)-[:OCCURRED_AT]->(l);

// rel_killed_crash_roaduser.csv -> [:KILLED]
LOAD CSV WITH HEADERS FROM 'file:///rel_killed_crash_roaduser.csv' AS row
MATCH (c:Crash {id: toInteger(row.crashID)}),
      (r:RoadUser {roadUserID: toInteger(row.roadUserID)})
CREATE (c)-[:KILLED]->(r);

// rel_during_crash_timecontext.csv -> [:DURING]
LOAD CSV WITH HEADERS FROM 'file:///rel_during_crash_timecontext.csv' AS row
MATCH (c:Crash {id: toInteger(row.crashID)}),
      (t:TimeContext {timeContextID: toInteger(row.timeContextID)})
CREATE (c)-[:DURING]->(t);

// Vehicle involvement relations ([:INVOLVED])
LOAD CSV WITH HEADERS FROM 'file:///rel_involved_crash_bus.csv' AS row
MATCH (c:Crash {id: toInteger(row.crashID)}),
      (v:Bus {vehicleID: toInteger(row.vehicleID)})
CREATE (c)-[:INVOLVED]->(v);

LOAD CSV WITH HEADERS FROM 'file:///rel_involved_crash_rigidtruck.csv' AS row
MATCH (c:Crash {id: toInteger(row.crashID)}),
      (v:HeavyRigidTruck {vehicleID: toInteger(row.vehicleID)})
CREATE (c)-[:INVOLVED]->(v);

LOAD CSV WITH HEADERS FROM 'file:///rel_involved_crash_articulated.csv' AS row
MATCH (c:Crash {id: toInteger(row.crashID)}),
      (v:ArticulatedTruck {vehicleID: toInteger(row.vehicleID)})
CREATE (c)-[:INVOLVED]->(v);
