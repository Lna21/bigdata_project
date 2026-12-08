"""
Bronze exploration with Spark (lab 07): first look at the 36 raw DGAC files (ASP_APT, 1990-2025).
Schema, number of rows, rows and airports per year, airports that opened or closed.
Run from the root of the project: python src/bronze/inspect_apt.py
"""

from pyspark.sql import SparkSession
from pyspark.sql import functions as F

INPUT_FILES = "data/apt/*.csv"

spark = SparkSession.builder.appName("inspect-apt").master("local[*]").getOrCreate()
spark.sparkContext.setLogLevel("ERROR")

# No inferSchema: every column is read as a string, as in the raw files
apt = spark.read.csv(INPUT_FILES, header=True, sep=";")

print("=== Schema ===")
apt.printSchema()

print("=== Number of rows ===")
print(apt.count())

print("=== Rows and airports per year ===")
apt.withColumn("year", F.substring(F.col("ANMOIS"), 1, 4)) \
    .groupBy("year") \
    .agg(F.count("*").alias("rows"), F.countDistinct("APT").alias("airports")) \
    .orderBy("year") \
    .show(40)

print("=== Number of years with traffic, per airport (airports that opened or closed) ===")
apt.groupBy("APT", "APT_NOM") \
    .agg(F.countDistinct(F.substring(F.col("ANMOIS"), 1, 4)).alias("years")) \
    .filter(F.col("years") < 36) \
    .orderBy("years") \
    .show(20, truncate=False)

print("=== Values with a decimal comma (freight columns) ===")
for column in ["APT_FRP_dep", "APT_FRP_arr"]:
    print(column, apt.filter(F.col(column).contains(",")).count())

print("=== Empty values per column ===")
apt.select([F.count(F.when(F.col(c).isNull(), c)).alias(c) for c in apt.columns]).show()

spark.stop()