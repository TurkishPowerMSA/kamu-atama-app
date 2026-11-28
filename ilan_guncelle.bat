@echo off
chcp 65001 >nul
title Kamu Atama - Canli Ilan Cek ve Siteyi Guncelle
cd /d "%~dp0scraper"

echo ==================================================
echo   KAMU ATAMA - AI DESTEKLI CANLI ILAN CEKME
echo ==================================================
echo.

if exist ".env" goto load_env

echo [!] Ilk kullanim: Supabase Edge Functions ^> Secrets
echo     altinda ekledigin SCRAPER_SYNC_KEY degerini gir:
echo.
set "USER_KEY="
set /p USER_KEY="SCRAPER_SYNC_KEY: "
if "%USER_KEY%"=="" goto empty_key
> ".env" echo SCRAPER_SYNC_KEY=%USER_KEY%
echo [OK] SCRAPER_SYNC_KEY scraper\.env dosyasina kaydedildi.
echo.

:load_env
set "SCRAPER_SYNC_KEY="
set "GEMINI_API_KEY="
set "GEMINI_API_KEY_2="
for /f "usebackq tokens=1,* delims==" %%A in (".env") do (
    if /I "%%A"=="SCRAPER_SYNC_KEY" set "SCRAPER_SYNC_KEY=%%B"
    if /I "%%A"=="GEMINI_API_KEY" set "GEMINI_API_KEY=%%B"
    if /I "%%A"=="GEMINI_API_KEY_2" set "GEMINI_API_KEY_2=%%B"
)
if "%SCRAPER_SYNC_KEY%"=="" goto missing_key

if not "%GEMINI_API_KEY%"=="" goto run_scraper
echo [!] Ucretsiz Gemini API Anahtari ^(aistudio.google.com/apikey^)
echo     ^(Birden fazla anahtar icin virgulle ayirabilirsin: key1,key2^)
set "USER_AI="
set /p USER_AI="GEMINI_API_KEY: "
if not "%USER_AI%"=="" (
    >> ".env" echo GEMINI_API_KEY=%USER_AI%
    set "GEMINI_API_KEY=%USER_AI%"
    echo [OK] GEMINI_API_KEY kaydedildi.
    echo.
)

:run_scraper
echo [*] kamuilan.sbb.gov.tr taraniyor, PDF'ler ve AI sartlari cozuluyor...
echo     ^(Ilk seferde 3-4 dakika surer, lutfen kapatmayin^)
echo.
py fetch_official_jobs.py
if errorlevel 1 goto run_error

echo.
echo [BASARILI] Tum canli ilanlar, akilli sartlar ve logolar yuklendi!
goto end

:empty_key
echo [HATA] Bos sifre girildi, iptal edildi.
goto end

:missing_key
echo [HATA] scraper\.env icinde SCRAPER_SYNC_KEY bulunamadi!
goto end

:run_error
echo.
echo [HATA] Tarama veya Supabase gonderimi sirasinda hata olustu!

:end
echo.
pause
