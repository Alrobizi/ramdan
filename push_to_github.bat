@echo off
echo Configuring Git...
git config user.email "s772055335@gmail.com"
git config user.name "Alrobizi"

echo Adding files...
git add .

echo Committing changes...
git commit -m "Initial commit"

echo Pushing to GitHub...
git branch -M main
git push -u origin main

echo Done.
pause
