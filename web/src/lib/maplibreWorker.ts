// MapLibre 6 은 워커 파일을 "자기 파일 옆"(import.meta.url)에서 찾습니다.
// Next 가 파일을 묶고 나면 그 자리에 워커가 없어 "Worker failed to load" 오류가 나므로,
// 번들러가 워커 파일을 함께 내보내도록 주소를 직접 알려 줍니다. 지도 화면에서 맨 먼저 import 합니다.
import { setWorkerUrl } from "maplibre-gl";

setWorkerUrl(new URL("maplibre-gl/dist/maplibre-gl-worker.mjs", import.meta.url).href);
