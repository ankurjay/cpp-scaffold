#!/bin/bash

show_help() {
    echo "Usage: $0 --dir /path/to/dir --project project_name"
    echo
    echo "This script creates a new C++ project directory structure as follows:"
    echo "project_name"
    echo "  - project_name"
    echo "  	- src/main.cpp (Main CPP file to write code)"
    echo "	- meson.build"
    echo "  - setup.sh (For first time setup)"
    echo "  - rebuild.sh (For subsequent rebuilding of the code after initial setup)"
    echo "  - cleanup.sh (Clean up the environment)"
    echo
    echo "Options:"
    echo "  --dir       Path to the parent directory"
    echo "  --project   Name of the project to create"
    echo "  -h, --help  Show this help message"
}

# --- Parse arguments ---
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_help
    exit 0
fi

while [[ "$#" -gt 0 ]]; do
    case "$1" in
        --dir)
            TARGET_DIR="$2"
            shift 2
            ;;
        --project)
            PROJECT_NAME="$2"
            shift 2
            ;;
        *)
            echo "Unknown parameter: $1"
            echo
            show_help
            exit 1
            ;;
    esac
done

# --- Validate inputs ---
if [[ -z "$TARGET_DIR" || -z "$PROJECT_NAME" ]]; then
    echo "Error: Missing required arguments."
    echo
    show_help
    exit 1
fi

# --- Paths ---
MAIN_PATH="$TARGET_DIR/$PROJECT_NAME"
INNER_PATH="$MAIN_PATH/$PROJECT_NAME"
SRC_PATH="$INNER_PATH/src"

# --- Create directories ---
echo "Creating project directory: $MAIN_PATH"
mkdir -p "$INNER_PATH"
mkdir -p "$SRC_PATH"

# --- Create meson.build inside INNER_PATH ---
cat > "$INNER_PATH/meson.build" <<EOF
project('$PROJECT_NAME', 'cpp')

executable('$PROJECT_NAME', 'src/main.cpp')
EOF

# --- Create script files ---
touch "$MAIN_PATH/setup.sh"
touch "$MAIN_PATH/cleanup.sh"
touch "$MAIN_PATH/rebuild.sh"
touch "$MAIN_PATH/README.md"

# --- Create src/main.cpp ---
cat > "$SRC_PATH/main.cpp" <<EOF
#include <iostream>

int main() {
    std::cout << "Hello World" << std::endl;
    return 0;
}
EOF

# --- Write setup.sh ---
cat > "$MAIN_PATH/setup.sh" <<EOF
#!/bin/bash

set -e

sudo apt update
sudo apt install python3-pip

if [ -d "myenv" ]; then
  echo "Removing existing virtual environment to do a clean install"
  rm -rf myenv
fi

echo "Activating Virtual Environment for Building Files"
python3 -m venv myenv
source myenv/bin/activate

echo "Installing Meson and Ninja via pip..."
pip install meson ninja

echo "Entering Project Folder..."
cd $PROJECT_NAME

if [ -d ".cache" ]; then
  rm -rf .cache
  echo "Removed clangd .cache to do a clean install"
fi

if [ -d "subprojects" ]; then
  rm -rf subprojects
  echo "Removed existing 'subprojects' directory to do a clean install"
fi

echo "Installing Gtest Wrap"
mkdir -p subprojects
meson wrap install gtest

echo "Installing Eigen Wrap"
meson wrap install eigen

if [ -d "build" ]; then
  rm -rf build
  echo "Removed existing 'build' directory to do a clean install"
fi

echo "Setting up Meson build directory..."
meson setup build

echo "Building project with Ninja..."
ninja -C build

echo "Clean Build complete!"
EOF

# --- Write cleanup.sh ---
cat > "$MAIN_PATH/cleanup.sh" <<EOF
#!/bin/bash

set -e

echo "Removing Python Environment..."
rm -rf myenv

echo "Entering Project Folder..."
cd $PROJECT_NAME

echo "Removing build folder..."
rm -rf build

echo "Removing subprojects..."
rm -rf subprojects

echo "Clean complete!"
EOF

# --- Write rebuild.sh ---
cat > "$MAIN_PATH/rebuild.sh" <<EOF
#!/bin/bash

set -e

source myenv/bin/activate

echo "Entering Project Folder..."
cd $PROJECT_NAME

if [ -d "build" ]; then
  echo "Running ninja in 'build' directory..."
  ninja -C build
else
  echo "'build' directory does not exist. Please run clean_setup.sh"
  exit 1
fi

echo "Build complete!"
EOF

# --- Make scripts executable ---
chmod +x "$MAIN_PATH/"*.sh

echo "Project structure and scripts created successfully."

