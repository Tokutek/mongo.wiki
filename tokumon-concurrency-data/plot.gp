set yrange [0:*]
set xlabel "# Threads"

set terminal postscript solid color

set output "tokumon-concurrency-inmem-pq-post-breakup.eps"
set title "Point Query Throughput"
set ylabel "Point Queries per second"
plot "inmem-van-pq.dat" u 1:(($2+$3)/2) w lp t "Vanilla", "inmem-tok-pq-post-breakup.dat" u 1:(($2+$3)/2) w lp t "TokuMon post breakup", "inmem-tok-pq.dat" u 1:(($2+$3)/2) w lp t "TokuMon"

set output "tokumon-concurrency-inmem-upd-post-breakup.eps"
set title "Update Throughput"
set ylabel "Updates per second"
plot "inmem-van-upd.dat" u 1:(($2+$3)/2) w lp t "Vanilla", "inmem-tok-upd-post-breakup.dat" u 1:(($2+$3)/2) w lp t "TokuMon post breakup", "inmem-tok-upd.dat" u 1:(($2+$3)/2) w lp t "TokuMon"

set output "tokumon-concurrency-inmem-sav-post-breakup.eps"
set title "Save Throughput"
set ylabel "Saves per second"
plot "inmem-van-sav.dat" u 1:(($2+$3)/2) w lp t "Vanilla", "inmem-tok-sav-post-breakup.dat" u 1:(($2+$3)/2) w lp t "TokuMon post breakup", "inmem-tok-sav.dat" u 1:(($2+$3)/2) w lp t "TokuMon"