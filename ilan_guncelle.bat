@echo off
chcp 65001 >nul
title Kamu Atama - Canli Ilan Cek ve Siteyi Guncelle
cd /d "%~dp0scraper"

echo ==================================================
echo   KAMU ATAMA - CANLI ILAN CEKME VE GUNCELLEME
echo ==================================================
echo.

if exist ".env" goto load_env

echo [!] Ilk kullanim: Supabase Dashboard ^> kamu-atama-app ^>
echo     Edge Functions ^> Secrets altinda ekledigin
echo     SCRAPER_SYNC_KEY degerini gir ^(bir kez sorulur^):
echo.
set "USER_KEY="
set /p USER_KEY="SCRAPER_SYNC_KEY: "
if "%USER_KEY%"=="" goto empty_key
> ".env" echo SCRAPER_SYNC_KEY=%USER_KEY%
echo [OK] Anahtar scraper\.env dosyasina kaydedildi.
echo.

:load_env
for /f "usebackq tokens=1,* delims==" %%A in (".env") do (
    if /I "%%A"=="SCRAPER_SYNC_KEY" set "SCRAPER_SYNC_KEY=%%B"
)
if "%SCRAPER_SYNC_KEY%"=="" goto missing_key

echo [*] kamuilan.sbb.gov.tr taraniyor ve PDF'ler cozuluyor...
echo     ^(Yaklasik 2-3 dakika surer, lutfen kapatmayin^)
echo.
py fetch_official_jobs.py
if errorlevel 1 goto run_error

echo.
echo [BASARILI] Tum canli ilanlar ve kurum logolari siteye yuklendi!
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
echo        Anahtar yanlissa scraper\.env dosyasini silip tekrar dene.

:end
echo.
pause
