// PRACTICE 4 - Graph Mining - Path search algorithms
// Student: Taban Biel Ngunar | ID: 762238 | Data Science and Engineering
// Database: airports (Neo4j)
// database:  a dumpfile
// 0.1 Drop old projections first, so this script can be run again
CALL gds.graph.exists('airportsUndirected') YIELD exists
WITH exists
WHERE exists
CALL gds.graph.drop('airportsUndirected') YIELD graphName
RETURN graphName;

CALL gds.graph.exists('airportsDirected') YIELD exists
WITH exists
WHERE exists
CALL gds.graph.drop('airportsDirected') YIELD graphName
RETURN graphName;

// 0.2 Undirected projection (used for the spanning tree in step 8 and for
//     any "no matter the direction" question)
CALL
  gds.graph.project(
    'airportsUndirected',
    'Airport',
    {TO: {orientation: 'UNDIRECTED', properties: 'distance'}}
  );

// 0.3 Directed projection (used for PageRank, Betweenness, Closeness, InDegree
//     and every "directed graph" shortest-path question)
CALL
  gds.graph.project(
    'airportsDirected',
    'Airport',
    {TO: {orientation: 'NATURAL', properties: 'distance'}}
  );

// 0.4 Check the real spelling of country names before filtering
MATCH (a:Airport)
RETURN DISTINCT a.country
ORDER BY a.country;

// 0.5 Check that both projections exist
CALL
  gds.graph.list(
  )
  YIELD graphName, nodeCount, relationshipCount, database, creationTime
RETURN graphName, nodeCount, relationshipCount, database, creationTime;

// 3. BASIC GRAPH ANALYSIS

// 3.1 General schema of the graph
CALL db.schema.visualization();

// 3.2 Labels, relationship types and property keys
CALL db.labels();
CALL db.relationshipTypes();
CALL db.propertyKeys();

// 3.3 Node and relationship count
MATCH (n:Airport)
RETURN count(n) AS totalAirports;
MATCH ()-[r:TO]->()
RETURN count(r) AS totalRelationships;

// 3.4 Airports by country (top 10)
MATCH (a:Airport)
RETURN a.country AS country, count(*) AS numAirports
ORDER BY numAirports DESC
LIMIT 10;

// 3.5 Degree stats (min, max, average) — shows how connected the network is
CALL gds.degree.stream('airportsDirected') YIELD nodeId, score
RETURN
  avg(score) AS avgDegree,
  min(score) AS minDegree,
  max(score) AS maxDegree;

// 3.6 Distance stats on the relationships (weights)
MATCH ()-[r:TO]->()
RETURN
  min(r.distance) AS minDistance,
  max(r.distance) AS maxDistance,
  avg(r.distance) AS avgDistance;

// 4. Shortest path (distance) from the German airport with the highest
//    Betweenness Centrality to ALL other nodes (directed graph)

// 4.1 Betweenness Centrality -> find the source airport in Germany
CALL gds.betweenness.stream('airportsDirected') YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS airport, score
WHERE airport.country = 'Germany'
RETURN airport.Label AS airportName, airport.Id AS id, score AS betweenness
ORDER BY betweenness DESC
LIMIT 1;

// 4.2 Single-source shortest path to ALL reachable nodes (directed).
//     Write the result as a new relationship type, same as we did in class
//     with gds.allShortestPaths.delta.write.
//     Replace 'GermanAirportName' with the Label you got in 4.1.
MATCH (source:Airport {Label: 'Frankfurt'})
CALL
  gds.allShortestPaths.delta.write(
    'airportsDirected',
    {
      sourceNode: source,
      relationshipWeightProperty: 'distance',
      writeRelationshipType: 'PATH_Germany_All',
      writeNodeIds: true,
      writeCosts: true
    }
  )
  YIELD relationshipsWritten
RETURN relationshipsWritten;

// 4.3 Read back the distance to every other airport
MATCH
  (source:Airport {Label: 'Frankfurt'})-[r:PATH_Germany_All]->(target:Airport)
RETURN target.Label AS destination, r.totalCost AS distanceKm
ORDER BY distanceKm ASC;

// 4.4 Rebuild the full route (node by node) for one specific destination,
//     Replace 'SomeDestination' with the airport you want to check.
MATCH
  (source:Airport {Label: 'Frankfurt'})-[r:PATH_Germany_All]->
  (dest:Airport {Label: 'Munich'})
WHERE r.nodeIds IS NOT NULL AND size(r.nodeIds) >= 2
WITH [id IN r.nodeIds | gds.util.asNode(id)] AS nodes
UNWIND range(0, size(nodes) - 2) AS i
WITH nodes[i] AS n1, nodes[i + 1] AS n2
MATCH (n1)-[rel:TO]-(n2)
RETURN n1, rel, n2;

// 5. Shortest path between the airport with the highest Closeness Centrality
//    in France and the airport with the highest Degree in Mexico (map)

// 5.1 Closeness Centrality in France
CALL gds.closeness.stream('airportsDirected') YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS airport, score
WHERE airport.country = 'France'
RETURN airport.Label AS airportName, airport.Id AS id, score AS closeness
ORDER BY closeness DESC
LIMIT 1;

// 5.2 Degree Centrality in Mexico
CALL gds.degree.stream('airportsDirected') YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS airport, score
WHERE airport.country = 'Mexico'
RETURN airport.Label AS airportName, airport.Id AS id, score AS degree
ORDER BY degree DESC
LIMIT 1;

// 5.3 Point-to-point shortest path, written to the graph (same pattern as the
//     Ultron -> Cheetah example in class, using gds.shortestPath.dijkstra.write).
//     Replace the two airport names with the ones found above.
MATCH (source:Airport {Label: 'Paris'})
MATCH (target:Airport {Label: 'Mexico City'})
CALL
  gds.shortestPath.dijkstra.write(
    'airportsDirected',
    {
      sourceNode: source,
      targetNode: target,
      relationshipWeightProperty: 'distance',
      writeRelationshipType: 'PATH_France_Mexico',
      writeNodeIds: true,
      writeCosts: true
    }
  )
  YIELD relationshipsWritten
RETURN relationshipsWritten;

// 5.4 Read the total distance and rebuild the route to show on the map
MATCH
  (source:Airport {Label: 'Paris'})-[r:PATH_France_Mexico]->
  (target:Airport {Label: 'Mexico City'})
RETURN r.totalCost AS distanceKm, r.nodeIds AS nodeIds;

MATCH
  (source:Airport {Label: 'Paris'})-[r:PATH_France_Mexico]->
  (target:Airport {Label: 'Mexico City'})
WHERE r.nodeIds IS NOT NULL AND size(r.nodeIds) >= 2
WITH [id IN r.nodeIds | gds.util.asNode(id)] AS nodes
UNWIND range(0, size(nodes) - 2) AS i
WITH nodes[i] AS n1, nodes[i + 1] AS n2
MATCH (n1)-[rel:TO]-(n2)
RETURN n1, rel, n2;
// Use the "n1" and "n2" nodes (they carry latitude/longitude and location)
// to plot this path on a map, or open it directly in Neo4j Bloom/Explore.

// 6. Route between the airport with the highest PageRank in Italy and the
//    airport with the highest Degree in the United States. Show origin,
//    total cost, running cost, and the node ids between origin and target.

// 6.1 PageRank in Italy
CALL gds.pageRank.stream('airportsDirected') YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS airport, score
WHERE airport.country = 'Italy'
RETURN airport.Label AS airportName, airport.Id AS id, score AS pageRank
ORDER BY pageRank DESC
LIMIT 1;

// 6.2 Degree Centrality in the United States
CALL gds.degree.stream('airportsDirected') YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS airport, score
WHERE airport.country = 'United States'
RETURN airport.Label AS airportName, airport.Id AS id, score AS degree
ORDER BY degree DESC
LIMIT 1;

// 6.3 Write and read the shortest path (replace the two airport names)
MATCH (source:Airport {Label: 'Rome'})
MATCH (target:Airport {Label: 'Atlanta'})
CALL
  gds.shortestPath.dijkstra.write(
    'airportsDirected',
    {
      sourceNode: source,
      targetNode: target,
      relationshipWeightProperty: 'distance',
      writeRelationshipType: 'PATH_Italy_USA',
      writeNodeIds: true,
      writeCosts: true
    }
  )
  YIELD relationshipsWritten
RETURN relationshipsWritten;

// 6.4 Origin airport, total cost, running (accumulated) cost per leg, and node ids
MATCH
  (source:Airport {Label: 'Rome'})-[r:PATH_Italy_USA]->
  (target:Airport {Label: 'Atlanta'})
RETURN
  source.Label AS originAirport,
  r.totalCost AS totalCost,
  r.costs AS runningCostPerLeg,
  r.nodeIds AS nodeIds;

// 7. Route between the airport with the highest InDegree in Spain and the
//    airport with the highest InDegree in Canada. Explore in Bloom/Explore
//    and get the total cost in kilometers with Cypher.

// 7.1 InDegree in Spain (REVERSE orientation counts incoming edges)
CALL
  gds.degree.stream(
    'airportsDirected',
    {orientation: 'REVERSE'}
  )
  YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS airport, score
WHERE airport.country = 'Spain'
RETURN airport.Label AS airportName, airport.Id AS id, score AS inDegree
ORDER BY inDegree DESC
LIMIT 1;

// 7.2 InDegree in Canada
CALL
  gds.degree.stream(
    'airportsDirected',
    {orientation: 'REVERSE'}
  )
  YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS airport, score
WHERE airport.country = 'Canada'
RETURN airport.Label AS airportName, airport.Id AS id, score AS inDegree
ORDER BY inDegree DESC
LIMIT 1;

// 7.3 Write the shortest path (replace both airport names)
MATCH (source:Airport {Label: 'Barcelona'})
MATCH (target:Airport {Label: 'Toronto'})
CALL
  gds.shortestPath.dijkstra.write(
    'airportsDirected',
    {
      sourceNode: source,
      targetNode: target,
      relationshipWeightProperty: 'distance',
      writeRelationshipType: 'PATH_Spain_Canada',
      writeNodeIds: true,
      writeCosts: true
    }
  )
  YIELD relationshipsWritten
RETURN relationshipsWritten;

// 7.4 Total cost in kilometers
MATCH
  (source:Airport {Label: 'Barcelona'})-[r:PATH_Spain_Canada]->
  (target:Airport {Label: 'Toronto'})
RETURN r.totalCost AS totalDistanceKm;

// 7.5 Rebuild the full path (open this same result in Neo4j Bloom/Explore
//     for the visual "whole graph from source to target" evidence)
MATCH
  (source:Airport {Label: 'Barcelona'})-[r:PATH_Spain_Canada]->
  (target:Airport {Label: 'Toronto'})
WHERE r.nodeIds IS NOT NULL AND size(r.nodeIds) >= 2
WITH [id IN r.nodeIds | gds.util.asNode(id)] AS nodes
UNWIND range(0, size(nodes) - 2) AS i
WITH nodes[i] AS n1, nodes[i + 1] AS n2
MATCH (n1)-[rel:TO]-(n2)
RETURN n1, rel, n2;

// 8. Graph of every node reachable (no matter the direction, no cycles) from
//    Cancun, keeping only the minimum-weight relationships
//    -> Minimum Weight Spanning Tree, same as the Flash Rebirth / Catwoman
//    example we did in class.

// 8.1 Write the spanning tree from Cancun
MATCH (source:Airport {Label: 'Cancun'})
CALL
  gds.spanningTree.write(
    'airportsUndirected',
    {
      sourceNode: source,
      relationshipWeightProperty: 'distance',
      writeProperty: 'Cost',
      writeRelationshipType: 'MWST_Cancun'
    }
  )
  YIELD effectiveNodeCount
RETURN effectiveNodeCount;

// 8.2 Show the tree (every edge Cancun's tree kept, all pointing away from
//     Cancun, with no cycles)
MATCH (n1:Airport)-[r:MWST_Cancun]->(n2:Airport)
RETURN n1.Label AS fromAirport, n2.Label AS toAirport, r.Cost AS costKm
ORDER BY costKm ASC;

// 8.3 Rebuild the tree with the original TO relationships so it can be
//     displayed as a normal graph (nodes + real edges)
MATCH (n1:Airport)-[r:MWST_Cancun]->(n2:Airport)
MATCH (n1)-[rel:TO]-(n2)
RETURN n1, rel, n2;

// 9. Minimum number of airports reachable from the airport with the highest
//    PageRank in England / United Kingdom. Which airports are left out?

// 9.1 PageRank in the United Kingdom
CALL gds.pageRank.stream('airportsDirected') YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS airport, score
WHERE airport.country = 'United Kingdom'
RETURN airport.Label AS airportName, airport.Id AS id, score AS pageRank
ORDER BY pageRank DESC
LIMIT 1;

// 9.2 Single-source shortest path to every reachable node (same write-based
//     pattern as step 4). Any airport that gets NO relationship written here
//     is simply not reachable from this source — that gives us the minimum
//     reachable set for free.
MATCH (source:Airport {Label: 'London'})
CALL
  gds.allShortestPaths.delta.write(
    'airportsDirected',
    {
      sourceNode: source,
      relationshipWeightProperty: 'distance',
      writeRelationshipType: 'PATH_UK_All',
      writeNodeIds: true,
      writeCosts: true
    }
  )
  YIELD relationshipsWritten
RETURN relationshipsWritten;

// 9.3 The reachable set (minimum number of airports you can reach)
MATCH (source:Airport {Label: 'London'})-[r:PATH_UK_All]->(target:Airport)
RETURN count(DISTINCT target) AS reachableAirports;

// 9.4 Airports that are left OUT of that route
MATCH (source:Airport {Label: 'London'})-[r:PATH_UK_All]->(reached:Airport)
WITH source, collect(DISTINCT reached) AS reachedList
MATCH (other:Airport)
WHERE NOT other IN reachedList AND other <> source
RETURN other.Label AS airportOutsideRoute, other.country AS country
ORDER BY country, airportOutsideRoute;

// 10. How many and which airports can you visit from Guadalajara without
//     going over 7,000 km, and without repeating any airport?

// 10.1 Single-source shortest path from Guadalajara to every other airport
MATCH (source:Airport {Label: 'Guadalajara'})
CALL
  gds.allShortestPaths.delta.write(
    'airportsDirected',
    {
      sourceNode: source,
      relationshipWeightProperty: 'distance',
      writeRelationshipType: 'PATH_Guadalajara_All',
      writeNodeIds: true,
      writeCosts: true
    }
  )
  YIELD relationshipsWritten
RETURN relationshipsWritten;

// 10.2 Keep only the airports whose shortest distance is 7,000 km or less
MATCH
  (source:Airport {Label: 'Guadalajara'})-[r:PATH_Guadalajara_All]->
  (target:Airport)
WHERE r.totalCost <= 7000 AND r.totalCost > 0
RETURN
  target.Label AS destinationAirport,
  target.country AS country,
  r.totalCost AS distanceKm
ORDER BY distanceKm ASC;

// 10.3 Count of how many airports you can visit within the 7,000 km limit
MATCH
  (source:Airport {Label: 'Guadalajara'})-[r:PATH_Guadalajara_All]->
  (target:Airport)
WHERE r.totalCost <= 7000 AND r.totalCost > 0
RETURN count(DISTINCT target) AS numberOfAirportsYouCanVisit;

// 11. Budget of 40,000 pesos at 20 pesos per km => 2,000 km maximum.
//     Which route can you afford? Show it on a map and show the spending
//     detail with Cypher.

// 11.1 Reuse the same PATH_Guadalajara_All relationships from step 10, this
//      time filtering by the money limit (2,000 km)
MATCH
  (source:Airport {Label: 'Guadalajara'})-[r:PATH_Guadalajara_All]->
  (target:Airport)
WHERE r.totalCost <= 2000 AND r.totalCost > 0
RETURN
  target.Label AS destinationAirport,
  r.totalCost AS distanceKm,
  round(r.totalCost * 20, 2) AS costInPesos,
  40000 - round(r.totalCost * 20, 2) AS remainingBudget
ORDER BY distanceKm DESC;
// The first row (the biggest distance that still stays under 2,000 km) is
// the route that uses your budget best without going over it.

// 11.2 Full spending detail for the route you finally choose
//      (replace 'ChosenDestination' with the airport you picked above)
MATCH
  (source:Airport {Label: 'Guadalajara'})-[r:PATH_Guadalajara_All]->
  (target:Airport {Label: 'ChosenDestination'})
RETURN
  r.totalCost AS totalDistanceKm,
  round(r.totalCost * 20, 2) AS totalCostPesos,
  [c IN r.costs | round(c * 20, 2)] AS runningCostPesosPerLeg,
  40000 - round(r.totalCost * 20, 2) AS remainingBudget;

// 11.3 Rebuild the route to plot it on a map (nodes carry latitude/longitude)
MATCH
  (source:Airport {Label: 'Guadalajara'})-[r:PATH_Guadalajara_All]->
  (target:Airport {Label: 'ChosenDestination'})
WHERE r.nodeIds IS NOT NULL AND size(r.nodeIds) >= 2
WITH [id IN r.nodeIds | gds.util.asNode(id)] AS nodes
UNWIND range(0, size(nodes) - 2) AS i
WITH nodes[i] AS n1, nodes[i + 1] AS n2
MATCH (n1)-[rel:TO]-(n2)
RETURN n1, rel, n2;

// CLEAN UP (optional — frees memory used by the GDS projections)

CALL gds.graph.drop('airportsDirected');
CALL gds.graph.drop('airportsUndirected');