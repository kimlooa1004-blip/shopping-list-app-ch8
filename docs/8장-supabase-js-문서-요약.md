# supabase-js 최신 문서 요약 (빌드 도구 없는 index.html 한 파일에서 쓰는 방법)

8.3.2.1목 b.2)의 결과다. Context7 MCP로 supabase-js 공식 문서를 찾아서 요약했다.

- 찾은 곳: Context7 라이브러리 `/supabase/supabase-js` (요청 버전 `2`)
- 문서가 가리키는 판: `v2.118.0` (README, postgrest-js README, realtime-js README)
- 실시간 구독 부분은 `/websites/supabase_guides`의 Realtime Postgres Changes 안내도 함께 봤다
- 확인한 날: 2026-12-03
- **이 요약을 만들면서 앱 코드(`index.html` 등)는 하나도 고치지 않았다.**

---

## 1. 불러오기 — 빌드 도구가 없을 때 두 가지 길

빌드 도구(npm, Vite 같은 것) 없이 HTML 파일 하나로 쓸 때는 CDN에서 바로 불러온다.
공식 README가 두 가지 길을 적어 둔다.

### a) ES 모듈로 불러오기 (권장, 이 앱이 쓰는 방식)

`<script type="module">` 안에서 `import`로 가져온다. 전역 변수가 생기지 않아 깔끔하다.

```html
<script type="module">
  import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js/+esm";
  const supabase = createClient("https://xyzcompany.supabase.co", "your-publishable-key");
</script>
```

주소 끝의 `+esm`이 jsDelivr에게 "ES 모듈 형태로 달라"는 뜻이다.
`@supabase/supabase-js@2.118.0/+esm`처럼 판을 콕 집어 적으면, 나중에 라이브러리가 바뀌어도 앱이 그대로 돈다.

### b) 보통 `<script>`로 불러오기 (UMD)

옛 방식이다. 불러오면 전역 변수 `supabase`가 생기고, 그 안에서 `createClient`를 꺼낸다.
이름이 겹치기 쉬워서(전역 `supabase`와 내가 만든 연결 객체) 변수 이름을 달리 둬야 한다.

```html
<script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
<script>
  const { createClient } = supabase;
  const _supabase = createClient("https://xyzcompany.supabase.co", "your-publishable-key");
</script>
```

unpkg(`https://unpkg.com/@supabase/supabase-js@2`)도 같은 길이다.

## 2. 연결 만들기

```js
const supabase = createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY);
```

- 첫째 인수는 내 프로젝트 주소(`https://<프로젝트ID>.supabase.co`)다.
- 둘째 인수는 **publishable(공개) 키**다. 브라우저에 그대로 적어도 되는 값이라,
  공개 저장소에 올라가도 된다. 대신 공개 키만으로 아무 일도 못 하게 막는 일은
  DB 쪽의 행 단위 보안(RLS)이 맡는다(8.4.3.3목, 8.5.3절).
- `service_role` 같은 비밀 키는 브라우저 코드에 절대 넣지 않는다.
- 선택 설정은 셋째 인수로 넣는다(예: `{ auth: { autoRefreshToken: false } }`).

## 3. 조회 · 추가 · 수정 · 삭제

네 가지 모두 `supabase.from("표이름")`으로 시작하고, `await`로 기다린 뒤
`{ data, error }` 두 칸을 받는다. **던지지 않고 돌려주므로 `error`를 반드시 확인한다.**

### 조회 — `select()`

```js
const { data, error } = await supabase
  .from("shop_items")
  .select("*")
  .order("created_at", { ascending: true });
```

- `select("id, text, done")`처럼 필요한 칸만 적을 수도 있다.
- 조건은 `.eq("done", false)`, `.neq(...)`, `.gt(...)` 같은 함수로 붙인다.

### 추가 — `insert()`

```js
const { data, error } = await supabase
  .from("shop_items")
  .insert({ text: "달걀" })
  .select();
```

- 끝에 `.select()`를 붙이면 방금 넣은 행을 돌려받는다. 안 붙이면 `data`가 `null`이다.
- 배열(`insert([{...}, {...}])`)을 주면 여러 줄을 한 번에 넣는다.

### 수정 — `update()`

```js
const { error } = await supabase
  .from("shop_items")
  .update({ done: true })
  .eq("id", itemId);
```

- **`update`와 `delete`에는 조건(`.eq` 등)을 반드시 붙인다.** 안 붙이면 표 전체가 바뀐다.

### 삭제 — `delete()`

```js
const { error, count } = await supabase
  .from("shop_items")
  .delete({ count: "exact" })
  .eq("id", itemId);
```

- `{ count: "exact" }`를 주면 실제로 몇 줄이 지워졌는지 `count`로 알려 준다.
  RLS에 막혀 한 줄도 안 지워졌으면 `error`는 `null`인데 `count`가 `0`으로 나온다
  (8.5.3.2목에서 거절을 확인할 때 쓰는 성질이다).

### 오류를 받는 두 가지 방식

기본은 위처럼 `{ data, error }`로 돌려받는 것이다.
`error`를 돌려받지 않고 `throw`하게 하려면 `.throwOnError()`를 붙이고 `try/catch`로 잡는다.

## 4. 실시간 구독 (postgres_changes)

채널을 하나 만들고, 그 채널에 `postgres_changes`를 듣겠다고 등록한 뒤 `subscribe()`한다.

```js
const channel = supabase
  .channel("shop_items-changes")        // 이름은 아무거나. 단 "realtime"은 못 씀
  .on(
    "postgres_changes",
    { event: "*", schema: "public", table: "shop_items" },
    (payload) => { console.log(payload); /* 목록을 다시 그림 */ }
  )
  .subscribe();
```

- `event`는 `"INSERT"`, `"UPDATE"`, `"DELETE"`, 또는 전부를 뜻하는 `"*"`다.
- `schema`는 보통 `"public"`, `table`은 표 이름이다.
- `filter: "user_id=eq.<값>"`을 더하면 일부 행만 듣는다.
- `.on(...)`을 여러 번 이어 붙이면 한 채널로 여러 가지를 들을 수 있다.
- `subscribe()`에 함수를 주면 상태를 받는다. `status === "SUBSCRIBED"`가 되면 준비된 것이다.
- 넘어오는 `payload`의 `payload.new`가 바뀐 뒤의 행, `payload.old`가 바뀌기 전의 행이다.
- 칸이 많은 표에서는 `select: ["id", "text"]`를 줘서 필요한 칸만 받을 수 있다(기본 키는 늘 들어온다).
- 실시간이 오려면 Supabase 쪽에서 그 표의 Realtime을 켜 둬야 한다.

## 5. index.html 한 파일에 담은 뼈대

```html
<script type="module">
  import { createClient } from "https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.118.0/+esm";

  const supabase = createClient("https://<프로젝트ID>.supabase.co", "<publishable 키>");

  async function load() {
    const { data, error } = await supabase.from("shop_items").select("*").order("created_at");
    if (error) { console.error(error); return; }
    draw(data);
  }

  async function add(text) {
    const { error } = await supabase.from("shop_items").insert({ text });
    if (error) console.error(error);
  }

  supabase
    .channel("shop_items-changes")
    .on("postgres_changes", { event: "*", schema: "public", table: "shop_items" }, load)
    .subscribe();

  load();
</script>
```

CDN에서 불러오므로 인터넷이 있어야 돌아간다. 파일은 여전히 `index.html` 하나뿐이고,
`npm install`이나 빌드 단계가 없다.
