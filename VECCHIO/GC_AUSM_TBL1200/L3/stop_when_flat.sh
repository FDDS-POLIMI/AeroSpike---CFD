#!/bin/bash
# Ferma SU2 quando il Cd di history_M7e.csv e' piatto.
# Pendenza (retta di regressione) del Cd sulle ultime N iterazioni < SOGLIA ogni 1000 it.
# Il restart e' scritto ogni 250 it, quindi fermare e' sicuro.
# Uso (secondo terminale, cartella L3):  bash stop_when_flat.sh [history_M7f.csv]
H=${1:-history_M7e.csv}; N=3000; SOGLIA=0.00003; CONTROLLO=120
echo "stop_when_flat: controllo $H ogni $CONTROLLO s, finestra $N it, soglia $SOGLIA /1000 it"
while true; do
  if [ ! -f $H ]; then echo "$(date +%H:%M) $H non ancora creato"; sleep $CONTROLLO; continue; fi
  R=$(tail -n $N $H | grep -v Time_Iter | awk -F, '{x=$3;y=$16;sx+=x;sy+=y;sxx+=x*x;sxy+=x*y;c++}
      END{b=(c>1)?(c*sxy-sx*sy)/(c*sxx-sx*sx):0; printf "%d %d %.6f %.2e\n",c,x,y,b*1000}')
  set -- $R
  echo "$(date +%H:%M) it $2  Cd $3  pendenza $4 /1000 it  (righe usate $1/$N)"
  if [ "$1" -ge $N ] && awk -v s=$4 -v t=$SOGLIA 'BEGIN{exit !((s<0?-s:s)<t)}'; then
     echo "Cd piatto: fermo SU2"; pkill -INT SU2_CFD; sleep 20; pkill SU2_CFD; exit 0
  fi
  sleep $CONTROLLO
done
