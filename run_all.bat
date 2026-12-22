@echo off
chcp 65001 > nul
setlocal
cd /d "%~dp0"

REM PostgreSQL connection settings
set "PSQL=C:\Program Files\PostgreSQL\18\bin\psql.exe"
set "PGHOST=localhost"
set "PGPORT=5433"
set "PGUSER=postgres"
set "PGDATABASE=vecdb"
set "PGCLIENTENCODING=UTF8"

echo ========================================
echo VECTOR SEARCH PROJECT
echo ========================================

if not exist "%PSQL%" goto error

set /p "PGPASSWORD=Enter PostgreSQL password: "

echo [1/8] Creating database schema...
"%PSQL%" -X -v ON_ERROR_STOP=1 -f "sql\1_generate_structure.sql"
if errorlevel 1 goto error

echo [2/8] Generating dataset...
"%PSQL%" -X -v ON_ERROR_STOP=1 -f "sql\2_generate_data.sql"
if errorlevel 1 goto error

echo [3/8] Calculating ground truth...
"%PSQL%" -X -v ON_ERROR_STOP=1 -f "sql\3_ground_truth.sql"
if errorlevel 1 goto error

echo [4/8] Running experiments...
"%PSQL%" -X -v ON_ERROR_STOP=1 -f "sql\4_experiments_part_1.sql"
if errorlevel 1 goto error

@REM "%PSQL%" -X -v ON_ERROR_STOP=1 -f "sql\4_experiments_part_2.sql"
@REM if errorlevel 1 goto error

@REM "%PSQL%" -X -v ON_ERROR_STOP=1 -f "sql\4_experiments_part_3.sql"
@REM if errorlevel 1 goto error

echo [5/8] Analyzing results...
"%PSQL%" -X -v ON_ERROR_STOP=1 -f "sql\5_analysis.sql"
if errorlevel 1 goto error

echo [6/8] Running search demo...
"%PSQL%" -X -v ON_ERROR_STOP=1 -f "sql\6_search_demo.sql"
if errorlevel 1 goto error

echo ========================================
echo PROJECT COMPLETED SUCCESSFULLY
echo ========================================

pause
exit /b 0

:error
set "PGPASSWORD="
echo ========================================
echo ERROR: PROJECT EXECUTION STOPPED
echo ========================================
pause
exit /b 1