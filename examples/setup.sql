CREATE DATABASE IF NOT EXISTS harding_mysql_demo;
USE harding_mysql_demo;

DROP TABLE IF EXISTS players;

CREATE TABLE players (
  id INT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(64) NOT NULL,
  score INT NOT NULL
);

INSERT INTO players (name, score) VALUES
  ('Ada', 1200),
  ('Linus', 950),
  ('Grace', 1337);
