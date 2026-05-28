const fs = require('fs');

async function fix() {
    const morphoHH = JSON.parse(fs.readFileSync('artifacts/lib/morpho-blue/src/Morpho.sol/Morpho.json', 'utf8'));

    const morphoOut = {
        abi: morphoHH.abi,
        bytecode: { object: morphoHH.bytecode }
    };

    let irmOut;
    try {
        const irmHH = JSON.parse(fs.readFileSync('artifacts/src/mocks/IrmMock.sol/IrmMock.json', 'utf8'));
        irmOut = {
            abi: irmHH.abi,
            bytecode: { object: irmHH.bytecode }
        };
    } catch (e) {
        console.log("IrmMock not found");
    }

    fs.mkdirSync('lib/morpho-blue/out/Morpho.sol', { recursive: true });
    fs.writeFileSync('lib/morpho-blue/out/Morpho.sol/Morpho.json', JSON.stringify(morphoOut));

    if (irmOut) {
        fs.mkdirSync('lib/morpho-blue-irm/out/AdaptiveCurveIrm.sol', { recursive: true });
        fs.writeFileSync('lib/morpho-blue-irm/out/AdaptiveCurveIrm.sol/AdaptiveCurveIrm.json', JSON.stringify(irmOut));
    }
}

fix();
