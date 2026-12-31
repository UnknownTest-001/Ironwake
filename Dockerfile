FROM emscripten/emsdk:4.0.10 AS wasm-build
RUN apt-get update && apt-get install -y --no-install-recommends python3-pip python3 python3-pil fonts-dejavu-core ninja-build && rm -rf /var/lib/apt/lists/*
RUN python3 -m pip install --no-cache-dir cmake==3.31.6
WORKDIR /workspace
COPY . .
RUN python3 scripts/generate_assets.py
RUN emcmake cmake -S . -B build-web -G Ninja -DIW_BUILD_WEB=ON -DIW_BUILD_NATIVE=OFF -DIW_BUILD_TESTS=OFF -DCMAKE_BUILD_TYPE=Release
RUN cmake --build build-web --parallel
RUN mkdir -p /workspace/dist
RUN cp -R web/. /workspace/dist/
RUN mkdir -p /workspace/dist/shaders /workspace/dist/assets
RUN cp shaders/*.wgsl /workspace/dist/shaders/
RUN cp build-web/game.js build-web/game.wasm /workspace/dist/
RUN cp assets/icon.png assets/icon.ico assets/thumbnail.png /workspace/dist/assets/

FROM nginx:1.27-alpine AS runtime
ENV NGINX_ENVSUBST_FILTER='^PORT$'
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=wasm-build /workspace/dist/ /usr/share/nginx/html/
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 CMD wget -q -O - http://127.0.0.1:${PORT:-8080}/healthz || exit 1
CMD ["nginx", "-g", "daemon off;"]
