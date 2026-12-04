@echo off
setlocal

pdflatex -interaction=nonstopmode -halt-on-error main.tex
if errorlevel 1 goto fehler

bibtex main
if errorlevel 1 goto fehler

pdflatex -interaction=nonstopmode -halt-on-error main.tex
if errorlevel 1 goto fehler

pdflatex -interaction=nonstopmode -halt-on-error main.tex
if errorlevel 1 goto fehler

echo.
echo Kompilierung abgeschlossen. Die PDF steht unter main.pdf.
pause
exit /b 0

:fehler
echo.
echo Fehler bei der Kompilierung. Siehe main.log und die Ausgabe oben.
pause
exit /b 1
