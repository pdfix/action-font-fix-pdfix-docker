#!/bin/bash

# This is local docker test during build and push action.
# Usage: ./test.sh [<PDFIX_NAME> <PDFIX_KEY>] (without license the fix test runs as PDFix SDK trial)

# Colors for output into console
GREEN='\033[0;32m'
RED='\033[0;31m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Function to print info messages
info() { echo -e "${PURPLE}$1${NC}"; }

# Function to print success messages
success() { echo -e "${GREEN}$1${NC}"; }

# Function to print error messages
error() { echo -e "${RED}ERROR: $1${NC}"; }

# Check if the required arguments are provided
if [ "$#" -ne 2 ]; then
    error "Usage: $0 <PDFIX_NAME> <PDFIX_KEY>"
    exit 1
fi

# init
pushd "$(dirname $0)" > /dev/null

EXIT_STATUS=0
DOCKER_IMAGE="font-fix-pdfix:test"
PLATFORM="--platform linux/amd64"
TEMPORARY_DIRECTORY=".test"
PDFIX_NAME=$1
PDFIX_KEY=$2

info "Building docker image..."
docker build $PLATFORM -t $DOCKER_IMAGE .

if [ -d "$(pwd)/$TEMPORARY_DIRECTORY" ]; then
    rm -rf $(pwd)/$TEMPORARY_DIRECTORY
fi
mkdir -p $(pwd)/$TEMPORARY_DIRECTORY

info "List files in /usr/font-fix"
docker run --rm $PLATFORM -v $(pwd):/data -w /data --entrypoint ls $DOCKER_IMAGE /usr/font-fix/

info "Test #01: Show help"
docker run --rm $PLATFORM -v $(pwd):/data -w /data $DOCKER_IMAGE --help > /dev/null
if [ $? -eq 0 ]; then
    success "passed"
else
    error "Failed to run \"--help\" command"
    EXIT_STATUS=1
fi

info "Test #02: Extract config"
docker run --rm $PLATFORM -v $(pwd):/data -w /data $DOCKER_IMAGE config -o $TEMPORARY_DIRECTORY/config.json > /dev/null
if [ -f "$(pwd)/$TEMPORARY_DIRECTORY/config.json" ]; then
    success "passed"
else
    error "config.json not saved"
    EXIT_STATUS=1
fi

info "Test #03: Fix missing unicode"
docker run --rm $PLATFORM -v $(pwd):/data -w /data $DOCKER_IMAGE fix-missing-unicode --name "$PDFIX_NAME" --key "$PDFIX_KEY" -i examples/7.21.7-t02-fail-a.pdf -o $TEMPORARY_DIRECTORY/7.21.7-t02-fail-a-fixed.pdf --params examples/params.json > /dev/null
if [ -f "$(pwd)/$TEMPORARY_DIRECTORY/7.21.7-t02-fail-a-fixed.pdf" ]; then
    success "passed"
else
    error "fix missing unicode failed on examples/7.21.7-t02-fail-a.pdf"
    EXIT_STATUS=1
fi

info "Cleaning up temporary files from tests"
rm -f $TEMPORARY_DIRECTORY/config.json
rm -f $TEMPORARY_DIRECTORY/7.21.7-t02-fail-a-fixed.pdf
rmdir $(pwd)/$TEMPORARY_DIRECTORY

info "Removing testing docker image"
docker rmi $DOCKER_IMAGE

popd > /dev/null

if [ $EXIT_STATUS -eq 1 ]; then
    error "One or more tests failed."
    exit 1
else
    success "All tests passed."
    exit 0
fi
