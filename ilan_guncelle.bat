@echo off
chcp 65001 >nul
title Kamu Atama - Canli Ilan Cek ve Siteyi Guncelle
cd /d "%~dp0scraper"

echo ==================================================
echo   KAMU ATAMA - CANLI ILAN CEKME VE GUNCELLEME
echo ==================================================
echo.

if not exist ".env" (
    echo [!] Ilk kullanim: Supabase Dashboard ^> kamu-atama-app ^>
    echo     Edge Functions ^> Secrets altinda ekledigin
    echo     SCRAPER_SYNC_KEY degerini gir ^(bir kez sorulur^):
    echo.
    set /p USER_KEY="SCRAPER_SYNC_KEY: "
    if "%USER_KEY%"=="" (
        echo [HATA] Bos sifre girildi, iptal edildi.
        pause
        exit /b 1
    )
    > ".env" echo SCRAPER_SYNC_KEY=%USER_KEY%
    echo [OK] Anahtar scraper\.env dosyasina kaydedildi.
    echo.
)

for /f "usebackq tokens=1,* delims==" %%A in (".env") do (
    if /I "%%A"=="SCRAPER_SYNC_KEY" set "SCRAPER_SYNC_KEY=%%B"
)

if "%SCRAPER_SYNC_KEY%"=="" (
    echo [HATA] scraper\.env icinde SCRAPER_SYNC_KEY bulunamadi!
    pause
    exit /b 1
)

echo [*] kamuilan.sbb.gov.tr taraniyor ve PDF'ler cozuluyor...
echo     ^(Yaklasik 2-3 dakika surer, lutfen kapatmayin^)
echo.
py fetch_official_jobs.py
if errorlevel 1 (
    echo.
    echo [HATA] Tarama veya Supabase gonderimi sirasinda hata olustu!
    echo        Anahtar yanlissa scraper\.env dosyasini silip tekrar dene.
) else (
    echo.
    echo [BASARILI] Tum canli ilanlar ve kurum logolari siteye yuklendi!
)

echo.
pause
