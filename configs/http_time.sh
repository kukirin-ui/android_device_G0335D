#!/system/bin/sh
# HTTP Date 响应头校时
# 依赖：/system/bin/toybox（nc / date）
# 用法：http_time.sh [重试次数] [间隔秒]
TRIES=${1:-1}
DELAY=${2:-10}
LOG=/data/local/tmp/http_time.log

fetch() {
    for host in www.baidu.com www.taobao.com www.qq.com; do
        D=$(printf 'HEAD / HTTP/1.0\r\nHost: %s\r\n\r\n' "$host" \
            | toybox nc -w 5 "$host" 80 2>/dev/null \
            | grep -i '^Date:' | head -1 | tr -d '\r')
        if [ -n "$D" ]; then
            echo "$D"
            return 0
        fi
    done
    return 1
}

apply() {
    # $1 = "Date: Mon, 30 Nov 2026 05:24:46 GMT"
    set -- $1
    day=$(echo "$3" | tr -d ',')
    mon=$4
    year=$5
    t=$6
    case $mon in
        Jan) m=01;; Feb) m=02;; Mar) m=03;; Apr) m=04;;
        May) m=05;; Jun) m=06;; Jul) m=07;; Aug) m=08;;
        Sep) m=09;; Oct) m=10;; Nov) m=11;; Dec) m=12;;
        *) return 1;;
    esac
    hh=${t%%:*}
    r=${t#*:}; mi=${r%%:*}; ss=${r#*:}
    case "$day$hh$mi$year$ss" in
        *[!0-9]*) return 1;;
    esac
    toybox date -u "${m}${day}${hh}${mi}${year}.${ss}" 2>/dev/null
}

i=1
while [ "$i" -le "$TRIES" ]; do
    D=$(fetch)
    if [ -n "$D" ]; then
        echo "$(toybox date) header: $D" >> "$LOG"
        if apply "$D"; then
            echo "$(toybox date) set ok" >> "$LOG"
            echo "SYNCED: $D -> $(toybox date)"
            exit 0
        fi
        echo "$(toybox date) apply failed: $D" >> "$LOG"
    else
        echo "$(toybox date) fetch failed (try $i/$TRIES)" >> "$LOG"
    fi
    i=$((i + 1))
    [ "$i" -le "$TRIES" ] && sleep "$DELAY"
done
echo "FAILED after $TRIES tries"
exit 1
