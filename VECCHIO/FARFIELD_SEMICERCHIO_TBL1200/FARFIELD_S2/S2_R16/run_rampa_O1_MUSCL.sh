#!/bin/bash
# Rampa M0.9 -> M7 con la procedura del paper: a ogni Mach prima AUSM 1o ordine (Mx_O1.cfg),
# poi AUSM + MUSCL (Mx.cfg) dal restart del 1o ordine.
# Uso:   bash run_rampa_O1_MUSCL.sh [numero_processi] [cfg_di_partenza]
# Es.:   bash run_rampa_O1_MUSCL.sh 8           -> tutta la rampa da M09_O1
#        bash run_rampa_O1_MUSCL.sh 8 M2_O1     -> riparte da M2_O1 (serve restart_M09.dat)
NP=${1:-4}
START=${2:-M09_O1}
GO=0
for S in M09 M2 M3 M4 M5 M6 M7; do
  for C in ${S}_O1 ${S}; do
    [ "$C" = "$START" ] && GO=1
    [ $GO -eq 0 ] && continue
    SOL=$(grep -E "^SOLUTION_FILENAME=" $C.cfg | awk '{print $2}')
    RST=$(grep -E "^RESTART_SOL=" $C.cfg | awk '{print $2}')
    if [ "$RST" = "YES" ] && [ ! -f "$SOL" ]; then
        echo "!!! $C parte da $SOL che non esiste: rampa interrotta"; exit 1
    fi
    echo "=== $(date '+%H:%M:%S')  avvio $C.cfg ($NP processi, da ${SOL}) ==="
    mpirun -n $NP SU2_CFD $C.cfg 2>&1 | tee log_$C.txt
    if [ ${PIPESTATUS[0]} -ne 0 ] || [ ! -f restart_$C.dat ]; then
        echo "!!! $C fallito o restart_$C.dat mancante: rampa interrotta"; exit 1
    fi
  done
done
[ $GO -eq 0 ] && { echo "!!! cfg di partenza '$START' non riconosciuto"; exit 1; }
echo "=== $(date '+%H:%M:%S')  rampa completata ==="
