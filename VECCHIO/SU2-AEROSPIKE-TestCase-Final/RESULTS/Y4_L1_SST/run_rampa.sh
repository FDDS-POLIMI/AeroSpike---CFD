#!/bin/bash
# Lancia la rampa di Mach M0.9 -> M7 in sequenza nella cartella corrente.
# Uso:   bash run_rampa.sh [numero_processi]      (default 4)
# Ogni step riparte dal restart del precedente; si ferma se uno step
# fallisce o non scrive il suo restart_Mx.dat.

NP=${1:-4}
STEPS="M09 M2 M3 M4 M5 M6 M7"

for S in $STEPS; do
    echo "=== $(date '+%H:%M:%S')  avvio $S.cfg ($NP processi) ==="
    mpirun -n $NP SU2_CFD $S.cfg 2>&1 | tee log_$S.txt
    if [ ${PIPESTATUS[0]} -ne 0 ] || [ ! -f restart_$S.dat ]; then
        echo "!!! $S fallito o restart_$S.dat mancante: rampa interrotta"
        exit 1
    fi
done
echo "=== $(date '+%H:%M:%S')  rampa completata ==="
