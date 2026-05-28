#!/bin/bash
# run_poc.sh

# Ensure bin/forge exists and is in PATH for hardhat-foundry plugin
mkdir -p bin
echo -e '#!/bin/sh\nif [ "$1" = "config" ]; then\n  echo "{\"src\":\"src\",\"cache_path\":\"cache\",\"test\":\"test/forge\",\"libs\":[\"lib\"]}"\nelse\n  exit 0\nfi' > bin/forge
chmod +x bin/forge
export PATH=$PWD/bin:$PATH

# Ensure artifacts are in the expected location for hardhat tests if they were compiled by foundry
# (In this environment they are already there or we just use hardhat to compile)

pnpm hardhat compile

# Run the PoC
pnpm hardhat test test/hardhat/LostAssetsExploit.spec.ts
