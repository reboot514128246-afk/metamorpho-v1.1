#!/bin/bash
set -e

# Setup mock forge to satisfy hardhat-foundry plugin
mkdir -p bin
echo '#!/bin/sh
if [ "$1" = "config" ]; then
    echo "{\"src\": \"src\", \"test\": \"test\", \"out\": \"out\", \"libs\": [\"lib\"], \"cache_path\": \"cache\"}"
fi' > bin/forge
chmod +x bin/forge
export PATH=$PWD/bin:$PATH

# Run the PoC
npx hardhat test test/hardhat/VulnerabilityPoC.spec.ts
