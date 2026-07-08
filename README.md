# Australian Road Safety Graph Database

A graph database project exploring fatal road crashes in Australia using Neo4j. Crashes, victims, vehicles, locations and time contexts are modelled as a property graph, then queried with Cypher to answer complex questions about crash patterns, vehicle involvement, and risk factors across regions and time periods.

**Pipeline:** ETL in R > property graph in Neo4j > analysis with Cypher.

This is a companion project to the [Australian Road Safety Data Warehouse](https://github.com/Luca-Covino/australian-road-safety-data-warehouse), which analyses the same domain with a relational star schema instead of a graph. Together they contrast dimensional modelling against graph modelling for the same dataset.

The full write-up, including the graph design rationale and all query outputs, is in [docs/report.pdf](docs/report.pdf).

## Data source

- **[Australian Road Deaths Database (ARDD)](https://www.bitre.gov.au/statistics/safety)** - published by the Bureau of Infrastructure and Transport Research Economics (BITRE). Records every fatal crash and road-related fatality in Australia since January 1989. A cleaned extract is used here (`data/raw/road_fatalities_clean.csv`): rows with missing/unknown values removed, a surrogate ID added, and derived columns (time of day, weekday/weekend category, Christmas/Easter period indicators) included.

## Repository structure

```
├── data/
│   ├── raw/            # Cleaned ARDD extract (ETL input)
│   └── neo4j/          # Node and relationship CSVs produced by the ETL
├── etl/
│   └── ETL.Rmd         # R notebook: builds node/relationship CSVs from the raw data
├── cypher/
│   ├── import.cypher   # LOAD CSV statements to build the graph in Neo4j
│   └── queries.cypher  # Analysis queries
├── docs/
│   └── report.pdf      # Full project report
└── images/             # Graph model diagram and query visualisations
```

## Graph model

The graph was designed with [Arrows](https://neo4j.com/labs/arrows/), following the property graph model: both vertices and edges carry their own key-value properties and descriptive labels.

![Property graph model](images/graph_model.png)

A property graph suits this data because:

- **Performance:** the data is highly connected, and a graph database traverses only the part of the graph a query needs rather than joining whole tables.
- **Flexibility:** new node types and relationships can be added without affecting existing queries.
- **Agility:** no fixed schema is required, so the model can evolve quickly.

Design decisions:

- **Crash is the central node** connecting all other entities, since every data point is contextualised by the crash itself.
- **Bus, ArticulatedTruck and HeavyRigidTruck are distinct nodes** linked via `INVOLVED`, rather than boolean properties on Crash. Filtering for crashes involving a vehicle type becomes a relationship traversal instead of a scan over every Crash node, and repetitive `busInvolvement: "No"` style attributes are avoided.
- **Derived time attributes live in a TimeContext node** (weekday/weekend category, time of day, holiday periods), keeping the Crash node focused on raw attributes while making time-context queries (e.g. crashes during Christmas) efficient. `dayweek` is stored on both Crash and TimeContext: the original day of the week is preserved on the crash, while the context node supports grouped weekday-vs-weekend queries.
- **Location is a separate node** to support geographic queries (e.g. SA4 regions with the most fatalities) and path analysis across LGAs.
- **RoadUser is modelled separately from Crash** so victim-level questions (e.g. number of young female drivers killed) remain answerable.

## ETL

[etl/ETL.Rmd](etl/ETL.Rmd) transforms the raw dataset into node and relationship CSVs in [data/neo4j/](data/neo4j/):

- **Nodes:** crashes, unique locations (LGA/SA4/remoteness/road type/state combinations), road users, unique time contexts, and one-row vehicle-type nodes.
- **Relationships:** `OCCURRED_AT` (crash to location), `KILLED` (crash to road user), `DURING` (crash to time context), and `INVOLVED` (crash to each vehicle type where involvement = "Yes").

Surrogate keys are assigned where the source data has no natural key (locations, road users, time contexts), and relationship files are built by merging the source rows back onto the deduplicated node tables.

## Building the graph

1. Copy the CSVs from `data/neo4j/` into your Neo4j database's `import` folder.
2. Run the statements in [cypher/import.cypher](cypher/import.cypher) (nodes first, then relationships).

## Example queries

All queries are in [cypher/queries.cypher](cypher/queries.cypher). A few highlights:

**Top 5 SA4 regions for fatal crashes during peak hours** (07:00-09:00 and 16:00-18:00):

| SA4 | Morning peak | Afternoon peak | Total |
|---|---|---|---|
| Wide Bay | 35 | 52 | 87 |
| Melbourne - South East | 25 | 38 | 63 |
| South Australia - South East | 26 | 34 | 60 |
| New England and North West | 19 | 39 | 58 |
| Capital Region | 25 | 31 | 56 |

**Motorcyclist fatalities in 100+ km/h zones by age group** - riders aged 40-64 dominate, suggesting age-targeted safety campaigns for high-speed roads:

| Age group | Fatalities |
|---|---|
| 40_to_64 | 325 |
| 26_to_39 | 100 |
| 65_to_74 | 83 |
| 17_to_25 | 77 |
| 75_or_older | 17 |
| 0_to_16 | 4 |

**Path analysis between LGAs** - variable-length path queries connect LGAs through shared crash characteristics. In the paths below, two crashes (pink) link locations (green) via a common time context (blue), meaning both crashes happened in the same day-of-week category, time of day and holiday period:

![Example path between LGAs](images/example_path_query.png)

## Graph data science

Beyond Cypher queries, graph algorithms offer further insights. Breadth-first search, for example, can start from a crash in a high-risk LGA and traverse outward to related crashes connected by shared features (vehicle type, road type, time context), surfacing recurring crash patterns that would be hard to spot with tabular analysis - and it does so efficiently by exploring the graph layer by layer.

## References

1. Oracle, "Introduction to Property Graphs," [Oracle Property Graph Documentation](https://docs.oracle.com/en/database/oracle/property-graph/25.2/spgdg/introduction-property-graphs.html), 2024.
2. Neo4j, "Arrows: A Graph Sketching Tool," [Neo4j Labs](https://neo4j.com/labs/arrows/).
3. Neo4j, "Breadth-First Search," [Neo4j Graph Data Science Documentation](https://neo4j.com/docs/graph-data-science/current/algorithms/bfs/), 2024.

## Origin

This project was originally completed as an assignment for a data warehousing unit
during my Master of Data Science, and has been restructured here as a standalone
project. The graph model, ETL code, and Cypher queries are my original submission. Queries 1–7 in [cypher/queries.cypher](cypher/queries.cypher)
answer analysis questions set by the unit, while queries 8–9 are my own. The
[companion data warehouse project](https://github.com/Luca-Covino/australian-road-safety-data-warehouse)
originated from the same unit.

