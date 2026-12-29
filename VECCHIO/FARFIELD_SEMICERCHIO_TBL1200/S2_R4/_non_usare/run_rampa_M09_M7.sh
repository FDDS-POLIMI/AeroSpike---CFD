#!/bin/bash
# Rampa corta per lo studio del farfield: M0.9 e poi direttamente M7.
#   M09_O1 -> M09 -> M7_O1 -> M7   (AUSM 1o ordine, poi AUSM + MUSCL)
# Ogni step riparte dal restart dello step precedente: lo script scrive una
# copia del cfg (_run_<step>.cfg) con SOLUTION_FILENAME = restart_<precedente>.dat,
# i cfg originali non vengono toccati.
# Uso:   bash run_rampa_M09_M7.sh [numero_processi] ["lista step"]
# Es.:   bash run_rampa_M09_M7.sh 8
#        bash run_rampa_M09_M7.sh 8 "M09_O1 M09 M3_O1 M3 M7_O1 M7"   (se M7_O1 diverge: passo intermedio a M3)
#        bash run_rampa_M09_M7.sh 8 "M7_O1 M7"                       (riparte da M7_O1, serve restart_M09.dat)
NP=${1:-4}
STEPS=${2:-"M09_O1 M09 M7_O1 M7"}
PREV=""
# se si riparte a meta', il restart precedente e' quello del Mach prima nella rampa standard
FIRST=$(echo $STEPS | awk '{print $1}')
case $FIRST in
  M09) PREV=M09_O1 ;; M7_O1) PREV=M09 ;; M7) PREV=M7_O1 ;; M3_O1) PREV=M09 ;; M3) PREV=M3_O1 ;;
esac
for C in $STEPS; do
  if [ ! -f $C.cfg ]; then echo "!!! $C.cfg non esiste: rampa interrotta"; exit 1; fi
  if [ -z "$PREV" ]; then
    RUN=$C.cfg
  else
    [ -f restart_$PREV.dat ] || { echo "!!! manca restart_$PREV.dat per $C: rampa interrotta"; exit 1; }
    RUN=_run_$C.cfg
    sed -E "s/^RESTART_SOL=.*/RESTART_SOL= YES/; s/^SOLUTION_FILENAME=.*/SOLUTION_FILENAME= restart_$PREV.dat/" $C.cfg > $RUN
  fi
  echo "=== $(date '+%H:%M:%S')  avvio $C ($NP processi, da ${PREV:-flusso libero}) ==="
  mpirun -n $NP SU2_CFD $RUN 2>&1 | tee log_$C.txt
  if [ ${PIPESTATUS[0]} -ne 0 ] || [ ! -f restart_$C.dat ]; then
      echo "!!! $C fallito o restart_$C.dat mancante: rampa interrotta"; exit 1
  fi
  PREV=$C
done
echo "=== $(date '+%H:%M:%S')  rampa completata ==="
