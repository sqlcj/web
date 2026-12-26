---
title: What Is sqlcj?
description: sqlcj is a SQL compiler for Java. It reads PostgreSQL queries and generates type-safe Java code from them.
tags: [java, sql, postgres, opensource]
date: 2026-12-27
---
sqlcj is a SQL compiler for Java. It reads the SQL queries of a project, checks them against the database schema, and generates the Java code that runs them. The queries are written in plain PostgreSQL, and the application calls them as normal Java methods. sqlcj is open source and free to use.

Most Java applications with a database need the same kind of code around every query. Something has to set the parameters, run the statement, read each column with the right type, and build an object from the result. Written by hand, this code is long and repetitive. With an ORM it disappears, but so does the SQL, because the framework decides which statements run. sqlcj keeps the SQL in the hands of the developer and generates only the repetitive part.

## A small example

A project with sqlcj has two kinds of SQL files. The first describes the tables. If the project uses a migration tool, such as Flyway, sqlcj can read its SQL migration files.

```sql
CREATE TABLE users
(
    id         BIGSERIAL   PRIMARY KEY,
    name       TEXT        NOT NULL,
    email      TEXT        NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

The second kind holds the queries. Each query has a name, and a short word that says how many rows it returns.

```sql
-- name: FindUserByEmail :optional
SELECT *
FROM users
WHERE email = :email;

-- name: ListUsers :many
SELECT *
FROM users
ORDER BY name;
```

From these files, sqlcj generates a class named `UserRepository` with one method for each query. The application uses it like any other class:

```java
Optional<UsersRow> user = userRepository.findUserByEmail("ada@example.com");
List<UsersRow> users = userRepository.listUsers();
```

`UsersRow` is generated too. It is a Java record with one field for each column of the table:

```java
public record UsersRow(
    Long id,
    String name,
    String email,
    OffsetDateTime createdAt
) {
}
```

Nobody had to write down that `email` is a `String` or that `created_at` becomes an `OffsetDateTime`. sqlcj takes the types from the `CREATE TABLE` statement. If a column can be null, its field is marked with `@Nullable`, and the IDE can warn about a missing check.

## How it works

sqlcj runs as a part of the Maven or Gradle build. There is also a command line version for projects without a build tool.

First it reads the schema files and works out what the tables look like. It applies every `CREATE TABLE` and `ALTER TABLE` in order, the way a migration tool would, but it does not need a running database for this. Then it reads the queries and compares them with those tables. A table or a column that does not exist stops the build, so a typo is found before the application starts. After that it writes the Java files, and the Java compiler continues with them as usual.

To read SQL, sqlcj uses the parser of PostgreSQL itself. There is no special query language to learn. Simple and complex queries are written as in any other PostgreSQL project.

A second command, `verify`, goes one step further. It connects to a PostgreSQL database and lets the database check every query without running it. The build checks the names of tables and columns, and `verify` also finds mistakes that only the database can see. Many projects have a database in their CI pipeline already, and `verify` fits there.

## What the generated code does

The generated code is plain Java. A method passes the SQL and its parameters to a small runtime library, which runs them through JDBC, and then turns each row into a record. There is no reflection and no proxy object. The code can be opened in the IDE, read from top to bottom, and stopped with a breakpoint.

Every query that the application runs can be found in a `.sql` file. Nothing is loaded in the background when a getter is called, and no `UPDATE` is sent because an object has changed. When a user should be renamed, there is a query that renames the user:

```sql
-- name: RenameUser :exec
UPDATE users
SET name = :name
WHERE id = :id;
```

```java
int renamed = userRepository.renameUser("Ada Lovelace", 1L);
```

The method returns the number of changed rows.

## How it differs from other tools

An ORM such as Hibernate starts with Java classes and creates SQL from them. sqlcj goes in the other direction. It starts with SQL and creates the Java classes.

A query builder such as jOOQ also checks queries early, but the queries are written in Java. With sqlcj they stay in SQL files, where they can be read, reviewed and tested by anyone who knows SQL.

`JdbcTemplate` and MyBatis keep the SQL as well. They connect it with Java classes while the program runs. sqlcj makes this connection during the build, and the result is code that the compiler can check.

## What it works with

sqlcj is made for Java and PostgreSQL. It has plugins for Maven and Gradle, and a Spring Boot starter that makes the generated repositories available as beans and includes them in `@Transactional`. It also works without any framework. In that case a repository only needs a `DataSource`.

sqlcj is developed in the open on [GitHub](https://github.com/sqlcj/sqlcj). The [Quickstart](/docs/latest/quickstart/) shows how to set up a project and run a first query.
