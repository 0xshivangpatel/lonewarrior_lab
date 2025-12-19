#!/bin/bash
#
# Initialize Git Repository for Lone Warrior Lab
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "Initializing Git repository for Lone Warrior Lab..."

# Initialize git if not already initialized
if [[ ! -d .git ]]; then
    git init
    echo "Git repository initialized"
else
    echo "Git repository already exists"
fi

# Create reports directory structure
mkdir -p reports/scenario_runs
touch reports/scenario_runs/.gitkeep

# Add all files
echo "Adding files to git..."
git add .

# Show status
echo ""
echo "Git status:"
git status

echo ""
echo "=========================================="
echo "Git repository initialized!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Review files to commit: git status"
echo "2. Create initial commit: git commit -m 'Initial commit: Lone Warrior Lab testing framework'"
echo "3. Add remote: git remote add origin <your-github-repo-url>"
echo "4. Push to GitHub: git push -u origin main"
echo ""
echo "Or run these commands:"
echo ""
echo "git commit -m 'Initial commit: Lone Warrior Lab testing framework'"
echo "git branch -M main"
echo "git remote add origin https://github.com/yourusername/lone-warrior-lab.git"
echo "git push -u origin main"
echo ""

exit 0
