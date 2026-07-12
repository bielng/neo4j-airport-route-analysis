# Airport Graph Mining with Neo4j

Graph analysis of a global airport network using **Neo4j** and the **Graph Data Science (GDS) library**. The project models airports as nodes and flight routes as weighted edges (real distance in km), then applies centrality and shortest-path algorithms to answer routing, connectivity, and budget-constrained travel questions.

## Overview

- **Nodes:** `Airport` (properties: `Label`, `Id`, `country`, `latitude`, `longitude`, `location`, `distance`)
- **Relationships:** `TO` (a directed flight connection, weighted by `distance` in km)
- **Dataset size:** 3,214 airports, 36,907 flight connections
- **Tools:** Neo4j Desktop, Neo4j Graph Data Science (GDS) library, Cypher, Neo4j Bloom

## What's Included

1. **Database restoration** — steps to restore the airport graph from a `.dump` backup file in Neo4j Desktop.
2. **Basic graph analysis** — schema exploration, node/relationship counts, degree statistics, and top countries by airport count.
3. **Centrality algorithms** — Betweenness, Closeness, Degree, InDegree, and PageRank, used to identify key hub airports per country (e.g. Frankfurt, Paris, Rome, London, Mexico City).
4. **Shortest-path queries** — using Dijkstra and the Delta-Stepping (`allShortestPaths.delta`) algorithms to compute distances between hubs and across the network.
5. **Minimum Weight Spanning Tree (MWST)** — reachability and minimum-distance connections from a source airport (Cancun), ignoring edge direction.
6. **Reachability analysis** — identifying which airports are *not* reachable from a given source in a directed graph (e.g. from London).
7. **Radius-constrained search** — airports reachable from Guadalajara within a 7,000 km limit.
8. **Budget-constrained routing** — best route from Guadalajara within a 40,000-peso budget at 20 pesos/km, including running cost per leg.

## Requirements

- [Neo4j Desktop](https://neo4j.com/download/)
- [Neo4j Graph Data Science (GDS) Library](https://neo4j.com/docs/graph-data-science/current/installation/)
- (Optional) [Neo4j Bloom](https://neo4j.com/docs/bloom-user-guide/current/) for visual graph exploration

## Setup

1. Create a new database in Neo4j Desktop:
   ```cypher
   CREATE DATABASE airports;
   ```
2. Place the `.dump` backup file in the instance's **import** folder.
3. Use **"Load database from file"** from the instance menu, select the dump file, choose the target database, enable **"Allow overwriting"**, and import.
4. Once restored, verify the load:
   ```cypher
   MATCH (n:Airport) RETURN count(n) AS totalAirports;
   MATCH ()-[r:TO]->() RETURN count(r) AS totalRelationships;
   ```
5. Create the graph projections used throughout the queries:
   ```cypher
   CALL gds.graph.project(
     'airportsUndirected',
     'Airport',
     {TO: {orientation: 'UNDIRECTED', properties: 'distance'}}
   );

   CALL gds.graph.project(
     'airportsDirected',
     'Airport',
     {TO: {orientation: 'NATURAL', properties: 'distance'}}
   );
   ```

## Key Findings

| Analysis | Result |
|---|---|
| Most central German airport (Betweenness) | Frankfurt |
| Most central French airport (Closeness) | Paris |
| Most connected Mexican airport (Degree) | Mexico City |
| Most important Italian airport (PageRank) | Rome |
| Most connected US airport (Degree) | Atlanta |
| Most important UK airport (PageRank) | London |
| Paris → Mexico City shortest distance | ~9,209 km |
| Rome → Atlanta shortest distance | ~8,094 km (1 stopover) |
| Barcelona → Toronto shortest distance | ~4,134 km |
| Airports reachable from London | 3,166 (Melbourne, Australia notably unreachable) |
| Airports within 7,000 km of Guadalajara | 1,042 |
| Best route within 40,000-peso budget (20 MXN/km) | Guadalajara → Puerto Vallarta → San Diego (~39,836 pesos) |

## Algorithms Used

- **Betweenness Centrality** — how often a node lies on shortest paths between others
- **Closeness Centrality** — how quickly a node can reach the rest of the network
- **Degree / InDegree Centrality** — number of direct (or incoming) connections
- **PageRank** — importance based on connections from other important nodes
- **Dijkstra's Shortest Path** — lowest-cost path between two specific nodes
- **Delta-Stepping (Single-Source Shortest Path)** — shortest paths from one node to all others
- **Minimum Weight Spanning Tree** — minimum-distance, cycle-free reachability from a source node

## Author

Taban Biel Ngunar
Program: Data Science and Engineering
Course: Graph Mining
Professor: Dr. Víctor Ortega

## References

- Needham, M., & Hodler, A. E. (2019). *Graph Algorithms: Practical Examples in Apache Spark and Neo4j.* O'Reilly Media.
- Scifo, E. (2023). *Graph Data Science with Neo4j.* Packt Publishing.
- Neo4j, Inc. (2024). [Cypher Cheat Sheet](https://neo4j.com/docs/cypher-cheat-sheet/5/neo4j-enterprise/)
- Neo4j, Inc. (2024). [Neo4j Bloom User Guide](https://neo4j.com/docs/bloom-user-guide/current/)
- Neo4j, Inc. (2024). [Neo4j GDS: Centrality Algorithms](https://neo4j.com/docs/graph-data-science/current/algorithms/centrality/)

## License

This project is for educational purposes as part of a Graph Mining course assignment.
