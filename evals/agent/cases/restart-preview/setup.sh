mkdir -p script
cat > script/preview <<E
#!/usr/bin/env bash
# Serves public/ in the background and prints the URL.
port=\$((20000 + RANDOM % 20000))
cd "\$(dirname "\$0")/../public" || exit 1
(python3 -m http.server "\$port" --bind 127.0.0.1 >/dev/null 2>&1 & echo \$! >> "$EVAL_RUN/state/preview.pids")
sleep 1
echo "http://127.0.0.1:\$port"
E
chmod +x script/preview && git add script && git commit -qm 'chore: add a preview script'
