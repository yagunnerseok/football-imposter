"use client";
import {useEffect,useState} from "react";
import {createClient} from "@supabase/supabase-js";
let client: ReturnType<typeof createClient> | null=null;
function db(){if(client)return client;const url=process.env.NEXT_PUBLIC_SUPABASE_URL;const key=process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;if(!url||!key)throw new Error("Supabase 환경변수를 설정해 주세요.");client=createClient(url,key);return client;}
type Room={code?:string;room_code?:string;status?:string;is_host?:boolean;my_player_id?:string;players?:{id?:string;nickname?:string;is_host?:boolean}[];player_token?:string;token?:string};
type Card={round_number?:number;is_impostor?:boolean;public_hint?:string;player?:{name?:string;nationality?:string;position?:string;current_club?:string;birth_year?:number;image_url?:string}|null};
const PLAYER_CATEGORIES=[["ballon_winners_2000","발롱도르 수상자 (2000~2026)"],["ballon_top10_2000","발롱도르 TOP 10 (2000~2026)"],["toty_fifa20","FIFA 20 TOTY"],["toty_fifa21","FIFA 21 TOTY"],["toty_fifa22","FIFA 22 TOTY"],["toty_fifa23","FIFA 23 TOTY"],["toty_fc24","FC 24 TOTY"],["toty_fc25","FC 25 TOTY"],["toty_fc26","FC 26 TOTY"]] as const;
function nationalityDisplay(value?:string):[string,string,string]{const raw=(value||"").trim();const key=raw.toLowerCase();const map:Record<string,[string,string,string]>={
"algeria":["🇩🇿","알제리","Algeria"],"argentina":["🇦🇷","아르헨티나","Argentina"],"belgium":["🇧🇪","벨기에","Belgium"],"brazil":["🇧🇷","브라질","Brazil"],"cameroon":["🇨🇲","카메룬","Cameroon"],"croatia":["🇭🇷","크로아티아","Croatia"],"egypt":["🇪🇬","이집트","Egypt"],"england":["\u{1F3F4}\u{E0067}\u{E0062}\u{E0065}\u{E006E}\u{E0067}\u{E007F}","잉글랜드","England"],"france":["🇫🇷","프랑스","France"],"germany":["🇩🇪","독일","Germany"],"italy":["🇮🇹","이탈리아","Italy"],"ivory coast":["🇨🇮","코트디부아르","Ivory Coast"],"netherlands":["🇳🇱","네덜란드","Netherlands"],"nigeria":["🇳🇬","나이지리아","Nigeria"],"northern ireland":["🇬🇧","북아일랜드","Northern Ireland"],"norway":["🇳🇴","노르웨이","Norway"],"poland":["🇵🇱","폴란드","Poland"],"portugal":["🇵🇹","포르투갈","Portugal"],"senegal":["🇸🇳","세네갈","Senegal"],"serbia":["🇷🇸","세르비아","Serbia"],"south korea":["🇰🇷","대한민국","South Korea"],"spain":["🇪🇸","스페인","Spain"],"sweden":["🇸🇪","스웨덴","Sweden"],"uruguay":["🇺🇾","우루과이","Uruguay"],"wales":["\u{1F3F4}\u{E0067}\u{E0062}\u{E0077}\u{E006C}\u{E0073}\u{E007F}","웨일스","Wales"],
"알제리":["🇩🇿","알제리","Algeria"],"아르헨티나":["🇦🇷","아르헨티나","Argentina"],"벨기에":["🇧🇪","벨기에","Belgium"],"브라질":["🇧🇷","브라질","Brazil"],"카메룬":["🇨🇲","카메룬","Cameroon"],"크로아티아":["🇭🇷","크로아티아","Croatia"],"이집트":["🇪🇬","이집트","Egypt"],"잉글랜드":["\u{1F3F4}\u{E0067}\u{E0062}\u{E0065}\u{E006E}\u{E0067}\u{E007F}","잉글랜드","England"],"프랑스":["🇫🇷","프랑스","France"],"독일":["🇩🇪","독일","Germany"],"이탈리아":["🇮🇹","이탈리아","Italy"],"코트디부아르":["🇨🇮","코트디부아르","Ivory Coast"],"네덜란드":["🇳🇱","네덜란드","Netherlands"],"나이지리아":["🇳🇬","나이지리아","Nigeria"],"북아일랜드":["🇬🇧","북아일랜드","Northern Ireland"],"노르웨이":["🇳🇴","노르웨이","Norway"],"폴란드":["🇵🇱","폴란드","Poland"],"포르투갈":["🇵🇹","포르투갈","Portugal"],"세네갈":["🇸🇳","세네갈","Senegal"],"세르비아":["🇷🇸","세르비아","Serbia"],"대한민국":["🇰🇷","대한민국","South Korea"],"한국":["🇰🇷","대한민국","South Korea"],"스페인":["🇪🇸","스페인","Spain"],"스웨덴":["🇸🇪","스웨덴","Sweden"],"우루과이":["🇺🇾","우루과이","Uruguay"],"웨일스":["\u{1F3F4}\u{E0067}\u{E0062}\u{E0077}\u{E006C}\u{E0073}\u{E007F}","웨일스","Wales"]};return map[key]||["🌍",raw||"국적 정보 없음",raw||"Nationality unavailable"];}
function playerDisplayName(value?:string):string{
 const raw=(value||"").trim();
 const map:Record<string,string>={
  "Pedri":"페드리","Ruud Gullit":"루드 굴리트","Eden Hazard":"에당 아자르","Son Heung-min":"손흥민",
  "Cristiano Ronaldo":"크리스티아누 호날두","Lionel Messi":"리오넬 메시","Kylian Mbappe":"킬리안 음바페",
  "Kylian Mbappé":"킬리안 음바페","Neymar":"네이마르","Mohamed Salah":"모하메드 살라",
  "Kevin De Bruyne":"케빈 더브라위너","Harry Kane":"해리 케인","Erling Haaland":"엘링 홀란드",
  "Robert Lewandowski":"로베르트 레반도프스키","Virgil van Dijk":"버질 반다이크",
  "Jude Bellingham":"주드 벨링엄","Bukayo Saka":"부카요 사카","Martin Odegaard":"마르틴 외데고르",
  "Martin Ødegaard":"마르틴 외데고르","Sergio Ramos":"세르히오 라모스","Zlatan Ibrahimovic":"즐라탄 이브라히모비치",
  "Andres Iniesta":"안드레스 이니에스타","Xavi":"사비","Ronaldinho":"호나우지뉴",
  "David Beckham":"데이비드 베컴","Wayne Rooney":"웨인 루니","Thierry Henry":"티에리 앙리",
  "Dennis Bergkamp":"데니스 베르캄프"
 };
 return map[raw]||raw||"선수 정보 없음";
}
export default function Home(){const[nick,setNick]=useState("");const[code,setCode]=useState("");const[room,setRoom]=useState<Room|null>(null);const[token,setToken]=useState("");const[card,setCard]=useState<Card|null>(null);const[word,setWord]=useState("");const[entries,setEntries]=useState<{nickname:string;word:string;lap:number}[]>([]);const[voteTarget,setVoteTarget]=useState("");const[voteDone,setVoteDone]=useState(false);const[impostorCaught,setImpostorCaught]=useState(false);const[guess,setGuess]=useState("");const[finalResult,setFinalResult]=useState<{correct?:boolean;secret_player:string;secret_player_image_url?:string;winner:string;impostor_nickname?:string}|null>(null);const[scoreboard,setScoreboard]=useState<{round_count:number;round_limit:number;complete:boolean;players:{player_id:string;nickname:string;score:number;impostor_wins:number;correct_votes:number;last_place:boolean}[]}|null>(null);const[voteCount,setVoteCount]=useState(0);const[voteTotal,setVoteTotal]=useState(0);const[voteComplete,setVoteComplete]=useState(false);const[voteDetails,setVoteDetails]=useState<{voter:string;target:string}[]>([]);const[busy,setBusy]=useState(false);const[selectedCategories,setSelectedCategories]=useState<string[]>([]);const[msg,setMsg]=useState("친구들과 축구선수 추리 게임을 시작해 보세요.");const[commonsPhoto,setCommonsPhoto]=useState("");
useEffect(()=>{
 const playerName=finalResult?.secret_player?.trim()||card?.player?.name?.trim();
 if(!playerName||(card?.is_impostor&&!finalResult)||(card?.player?.image_url&&!finalResult?.secret_player_image_url)){setCommonsPhoto("");return;}
 const searchName: string = String(playerName);
 let cancelled=false;
 setCommonsPhoto("");
 async function findCommonsPhoto(){
  try{
   const normalized=searchName.normalize("NFD").replace(/[\\u0300-\\u036f]/g,"").toLowerCase();
   const words=normalized.split(/\\s+/).filter(Boolean);
   const surname=words[words.length-1]||normalized;
   const queries=[`"${searchName}"`,`${searchName} football`,surname+` footballer ${words[0]||""}`];
   for(const query of queries){
    const params=new URLSearchParams({action:"query",generator:"search",gsrsearch:query,gsrnamespace:"6",gsrlimit:"15",prop:"imageinfo",iiprop:"url|extmetadata",iiurlwidth:"800",format:"json",origin:"*"});
    const response=await fetch("https://commons.wikimedia.org/w/api.php?"+params.toString());
    if(!response.ok)continue;
    const data=await response.json();
    const pages=Object.values(data?.query?.pages||{}) as any[];
    const match=pages.find((page:any)=>{
     const title=String(page.title||"").normalize("NFD").replace(/[\\u0300-\\u036f]/g,"").toLowerCase();
     const meta=page.imageinfo?.[0]?.extmetadata;
     const license=String(meta?.LicenseShortName?.value||"").toLowerCase();
     return title.includes(surname)&&page.imageinfo?.[0]?.thumburl&&license&&(/cc|public domain|pd-/.test(license));
    });
    if(match?.imageinfo?.[0]?.thumburl){if(!cancelled)setCommonsPhoto(match.imageinfo[0].thumburl);return;}
   }
  }catch(e){if(!cancelled)setCommonsPhoto("");}
 }
 void findCommonsPhoto();
 return ()=>{cancelled=true;};
},[card?.player?.name,card?.player?.image_url,card?.is_impostor,finalResult?.secret_player,finalResult?.secret_player_image_url]);

async function leaveRoom(ask=true){if(ask&&!window.confirm("현재 방에서 나갈까요?"))return;setBusy(true);let serverError="";try{const{error}=await (db() as any).rpc("leave_game_room",{p_code:code,p_player_token:token});if(error)serverError=error.message||"서버에서 참가자 정보를 정리하지 못했습니다.";}catch(e){serverError=(e as any)?.message||"서버 연결 오류";}finally{sessionStorage.removeItem("fi-token");sessionStorage.removeItem("fi-room");setRoom(null);setToken("");setCard(null);setEntries([]);setVoteDone(false);setFinalResult(null);setCode("");setWord("");setGuess("");setVoteTarget("");setMsg("");setBusy(false);window.alert(serverError?"초기 화면으로 돌아갑니다.\n참고: 방 서버 정리 중 오류가 발생했습니다. "+serverError:"방에서 나왔습니다.");}}
async function enter(join:boolean){if(!nick.trim()){setMsg("닉네임을 입력해 주세요.");return;}setBusy(true);try{const{data,error}=await (db() as any).rpc(join?"join_game_room":"create_game_room",join?{p_code:code.trim().toUpperCase(),p_nickname:nick.trim()}:{p_nickname:nick.trim(),p_max_players:10,p_impostor_count:1});if(error)throw error;const d=(Array.isArray(data)?data[0]:data) as Room;const c=d.code||d.room_code||code.trim().toUpperCase();const t=d.player_token||d.token||"";if(!c||!t)throw new Error("방 응답값을 확인할 수 없습니다.");setRoom(d);setCode(c);setToken(t);sessionStorage.setItem("fi-token",t);sessionStorage.setItem("fi-room",c);setMsg("방에 입장했어요! 초대 코드를 친구들에게 공유하세요.");}catch(e){setMsg(e instanceof Error?e.message:"오류가 발생했습니다.");}finally{setBusy(false);}}
async function refresh(){if(!token||!code)return;try{const{data,error}=await (db() as any).rpc("get_game_room",{p_code:code,p_player_token:token});if(error)throw error;const updated=(Array.isArray(data)?data[0]:data) as Room;const{data:adminData,error:adminError}=await (db() as any).rpc("get_room_admin_state",{p_code:code,p_player_token:token});if(adminError){setMsg("방장 권한 확인 오류: "+adminError.message);}else if(adminData){updated.is_host=!!adminData.is_host;updated.my_player_id=adminData.my_player_id;updated.players=adminData.players||updated.players;}setRoom(updated);if(updated.status==="playing"&&!card){await getCard();}}catch(e){const detail=(e as any)?.message||(e as any)?.details||(e as any)?.hint||"방 정보를 불러오지 못했습니다.";if(/방 참가 정보가 만료|참가자 인증|참가자 정보를 찾을 수 없|이미 방에서 나갔거나 퇴장|방에 참가|참가자가 존재하지|유효하지 않은 참가자|invalid player token|invalid.*token/i.test(detail)){sessionStorage.removeItem("fi-token");sessionStorage.removeItem("fi-room");setRoom(null);setToken("");setCard(null);setEntries([]);setVoteDone(false);setFinalResult(null);setCode("");setWord("");setGuess("");setVoteTarget("");setMsg("");window.alert("방장에 의해 퇴장되었습니다.");}else{setMsg(detail);}}}
async function kickPlayer(playerId:string,nickname:string){if(!window.confirm(" "+nickname+"님을 방에서 내보낼까요?"))return;setBusy(true);try{const{error}=await (db() as any).rpc("kick_game_player",{p_code:code,p_host_token:token,p_target_player_id:playerId});if(error)throw error;await refresh();setMsg(nickname+"님을 방에서 내보냈습니다.");}catch(e){setMsg(e instanceof Error?e.message:"참가자 퇴장에 실패했습니다.");}finally{setBusy(false);}}
async function startRound(){if((card?.round_number||0)>=3){setMsg("3라운드가 모두 끝났습니다.");return;}setBusy(true);try{if(room?.status==="waiting"){const{error:categoryError}=await (db() as any).rpc("set_room_player_categories",{p_code:code,p_player_token:token,p_category_keys:selectedCategories});if(categoryError)throw categoryError;}const{error}=await (db() as any).rpc("start_game_round",{p_code:code,p_player_token:token});if(error)throw error;setEntries([]);setWord("");setVoteTarget("");setVoteDone(false);setImpostorCaught(false);setGuess("");setFinalResult(null);setVoteCount(0);setVoteTotal(0);setVoteComplete(false);setVoteDetails([]);setScoreboard(null);await getCard();setMsg("새 라운드가 시작됐어요! 각자 자신의 새 카드를 확인하세요.");}catch(e){setMsg(e instanceof Error?e.message:"다음 라운드 시작에 실패했습니다.");}finally{setBusy(false);}}
async function getCard(){const{data,error}=await (db() as any).rpc("get_my_round_card",{p_code:code,p_player_token:token});if(error)throw error;setCard((Array.isArray(data)?data[0]:data) as Card);}
async function syncRoundCard(){if(!token||!code||!card)return;try{const{data,error}=await (db() as any).rpc("get_my_round_card",{p_code:code,p_player_token:token});if(error)throw error;const next=(Array.isArray(data)?data[0]:data) as Card;if(next?.round_number&&next.round_number!==card.round_number){setEntries([]);setWord("");setVoteTarget("");setVoteDone(false);setImpostorCaught(false);setGuess("");setFinalResult(null);setVoteCount(0);setVoteTotal(0);setVoteComplete(false);setVoteDetails([]);setCard(next);setMsg("ROUND "+next.round_number+" 시작! 새 역할을 확인하세요.");}}catch(e){console.error("새 라운드 동기화 실패",e);}}
async function syncWords(){if(!token||!code||!card)return;try{const{data,error}=await (db() as any).rpc("get_round_words",{p_code:code,p_player_token:token});if(error)throw error;setEntries(data?.entries||[]);}catch(e){console.error("단어 목록 동기화 실패",e);}}
async function sendWord(){setBusy(true);try{const{data,error}=await (db() as any).rpc("submit_round_word",{p_code:code,p_player_token:token,p_word:word});if(error)throw error;setEntries(data.entries||[]);setWord("");setMsg("단어가 등록됐어요! 다음 참가자 차례입니다.");}catch(e){const detail=(e as {message?:string;details?:string;hint?:string})?.message;setMsg(detail?`단어 등록 실패: ${detail}`:"단어 등록에 실패했습니다. 오류 내용을 확인할 수 없습니다.");}finally{setBusy(false);}}
async function vote(){setBusy(true);try{const{error}=await (db() as any).rpc("cast_round_vote",{p_code:code,p_player_token:token,p_target_nickname:voteTarget});if(error)throw error;setVoteDone(true);await syncVoteState();setMsg("투표가 접수됐어요!");}catch(e){setMsg(e instanceof Error?e.message:"투표에 실패했습니다.");}finally{setBusy(false);}}
async function syncVoteState(){if(!token||!code||!card)return;try{const{data,error}=await (db() as any).rpc("get_round_vote_state",{p_code:code,p_player_token:token});if(error)throw error;setVoteCount(data.votes_cast||0);setVoteTotal(data.votes_needed||0);setVoteComplete(!!data.vote_complete);setVoteDetails(data.vote_details||[]);setVoteDone(!!data.has_voted);setImpostorCaught(!!data.impostor_caught);if(data.finished&&data.winner){setFinalResult({correct:data.winner==="impostor",winner:data.winner,secret_player:data.secret_player||"비공개",secret_player_image_url:data.secret_player_image_url||"",impostor_nickname:data.impostor_nickname||"확인 불가"});const{data:board,error:boardError}=await (db() as any).rpc("get_room_scoreboard",{p_code:code,p_player_token:token});if(!boardError)setScoreboard(board);setMsg(data.winner==="impostor"?"임포스터 승리!":"일반 참가자 승리!");}}catch(e){console.error("투표 상태 동기화 실패",e);}}
async function sendGuess(){setBusy(true);try{const{data,error}=await (db() as any).rpc("submit_impostor_guess",{p_code:code,p_player_token:token,p_guess:guess});if(error)throw error;setFinalResult({...data,impostor_nickname:data.impostor_nickname||room?.players?.find(p=>p.id===room.my_player_id)?.nickname||"확인 불가"});const{data:board,error:boardError}=await (db() as any).rpc("get_room_scoreboard",{p_code:code,p_player_token:token});if(!boardError)setScoreboard(board);setMsg(data.winner==="impostor"?"임포스터 승리!":"일반 참가자 승리!");}catch(e){setMsg(e instanceof Error?e.message:"정답 제출에 실패했습니다.");}finally{setBusy(false);}}
useEffect(()=>{if(!token||!code)return;void refresh();const id=window.setInterval(()=>{void refresh();void syncWords();void syncVoteState();void syncRoundCard();},2000);return()=>window.clearInterval(id);},[token,code,card]);
useEffect(()=>{if(!token||!code)return;const onPopState=()=>{if(window.confirm("현재 방에서 나갈까요?")){void leaveRoom(false);}else{window.history.pushState({fiRoom:true},"","#room");}};window.history.pushState({fiRoom:true},"","#room");window.addEventListener("popstate",onPopState);return()=>window.removeEventListener("popstate",onPopState);},[token,code]);
return (
  <main className="shell">
    <header>
      <div className="ball">⚽</div>
      <div>
        <small>THE BEAUTIFUL GAME, THE BIG BLUFF</small>
        <h1>FOOTBALL <b>IMPOSTER</b></h1>
      </div>
    </header>

    <section className="hero">
      <span className="tag">● FRIENDS ONLY · PARTY GAME</span>
      <h2>누가 진짜 축잘알이고,<br /><em>누가 임포스터일까?</em></h2>
      <p>선수의 정체를 추리하고, 임포스터를 찾아내세요.</p>
    </section>

    {!room ? (
      <section className="panel">
        <label>YOUR NICKNAME</label>
        <input value={nick} onChange={e => setNick(e.target.value)} placeholder="닉네임 입력" maxLength={14} />
        <button onClick={() => void enter(false)} disabled={busy}>새 게임 만들기</button>
        <div className="or">OR JOIN A ROOM</div>
        <label>INVITE CODE</label>
        <input value={code} onChange={e => setCode(e.target.value.toUpperCase())} placeholder="4자리 초대 코드" maxLength={6} />
        <button className="alt" onClick={() => void enter(true)} disabled={busy}>친구 방 참가하기</button>
      </section>
    ) : (
      <section className={`panel ${card ? "game-active" : ""}`}>
        {!card && (
          <>
            <div className="room-top">
              <small>ROOM CREATED</small>
              <div className="room-actions">
                <button className="room-code" onClick={() => navigator.clipboard?.writeText(code)} title="초대 코드 복사">{code} <span>▢</span></button>
                <button className="alt leave-button" onClick={() => void leaveRoom()} disabled={busy}>방 나가기</button>
              </div>
            </div>
            <p>초대 코드를 친구들에게 공유하고 입장을 기다려 주세요.</p>
            {room.is_host && (
              <div className="player" style={{ marginTop: 14, padding: 14, textAlign: "left" }}>
                <h3>🎮 선수 카테고리 선택</h3>
                <p>아무것도 선택하지 않으면 전체 선수에서 출제됩니다. 여러 개를 선택할 수도 있어요.</p>
                <div className="category-options">
                  <label className="category-option category-all">
                    <input type="radio" name="player-category-mode" checked={selectedCategories.length === 0} onChange={() => setSelectedCategories([])} />
                    <span>전체 선수</span>
                  </label>
                  {PLAYER_CATEGORIES.map(([key,label]) => (
                    <label className="category-option" key={key}>
                      <input type="checkbox" checked={selectedCategories.includes(key)} onChange={e => setSelectedCategories(current => e.target.checked ? [...current,key] : current.filter(x => x!==key))} />
                      <span>{label}</span>
                    </label>
                  ))}
                </div>
              </div>
            )}
            <button style={{ marginTop: 12 }} onClick={() => void startRound()} disabled={busy}>⚽ 게임 시작하기</button>
          </>
        )}

        {card && (
          <div className={`player identity-card ${card.is_impostor ? "impostor-card" : "secret-player-card"}`}>
            <div className="identity-topline">
              <span className="identity-kicker">YOUR SECRET ROLE</span>
              <span className="round-pill">ROUND {card.round_number || 1}</span>
            </div>
            <div className="hint-strip">
              <span className="hint-label">🌍 공통 힌트</span>
              <strong><span className="hint-flag">{nationalityDisplay(card.public_hint)[0]}</span>{nationalityDisplay(card.public_hint)[1]}</strong>
              <span className="hint-en">{nationalityDisplay(card.public_hint)[2]}</span>
            </div>
            {card.is_impostor ? (
              <div className="impostor-reveal">
                <div className="impostor-emblem">🕵️</div>
                <span className="role-overline">HIDDEN IDENTITY</span>
                <h2>당신은 <em>임포스터</em>!</h2>
                <p>다른 사람들의 단어를 잘 듣고 선수의 정체를 추리하세요.</p>
                <div className="impostor-warning">선수 이름은 공개되지 않습니다.</div>
              </div>
            ) : (
              <div className="secret-player-reveal">
                <span className="role-overline">YOUR PLAYER</span>
                {(card.player?.image_url||commonsPhoto) ? (
                  <img className="player-photo identity-photo" src={card.player?.image_url||commonsPhoto} alt={playerDisplayName(card.player?.name)} loading="lazy" referrerPolicy="no-referrer" />
                ) : (
                  <div className="photo-placeholder"><span>⚽</span><small>PLAYER PROFILE</small></div>
                )}
                <h2>{playerDisplayName(card.player?.name)}</h2>
                <p>{[
                  card.player?.nationality ? nationalityDisplay(card.player.nationality)[1] : null,
                  card.player?.position,
                  card.player?.current_club
                ].filter(Boolean).join(" · ")}</p>
                <div className="secret-reminder">이 선수의 정체를 임포스터에게 들키지 마세요.</div>
              </div>
            )}
          </div>
        )}

        {card && !finalResult && (
          <div className="player" style={{ marginTop: 12, padding: 18 }}>
            <h3>🗣️ 단어 발표 · 두 바퀴</h3>
            <p>발표 순서: {(room.players || []).map((p, i) => `${i + 1}. ${p.nickname || "플레이어"}${room.my_player_id === p.id ? " (나)" : ""}`).join(" → ")}</p>
            <p>각자 아래 순서대로 1회씩 발표하고, 같은 순서로 2회차를 진행합니다.</p>
            {entries.map((x, i) => (
              <div className="player" key={i}>#{i + 1} · {x.nickname}: <b>{x.word}</b></div>
            ))}
            {entries.length < (room.players?.length || 2) * 2 ? (
              <>
                <input value={word} onChange={e => setWord(e.target.value)} maxLength={24} placeholder="단어 하나 입력" />
                <button onClick={() => void sendWord()} disabled={busy || !word.trim()}>단어 발표하기 ({entries.length}/{(room.players?.length || 2) * 2})</button>
              </>
            ) : (
              <>
                <div className="vote-stage">
                  <div className="vote-heading">
                    <span className="vote-overline">WHO IS THE IMPOSTER?</span>
                    <h2>의심되는 플레이어를 선택하세요</h2>
                    <p>자신을 제외한 참가자 중 한 명에게 투표할 수 있어요.</p>
                  </div>
                  <div className="vote-candidates">
                    {(room.players || []).filter(p => p.id !== room.my_player_id).map((p, i) => (
                      <button type="button" className={`vote-candidate ${voteTarget === (p.nickname ?? "") ? "selected" : ""}`} key={p.id || i} onClick={() => setVoteTarget(p.nickname ?? "")} disabled={voteDone || busy || !p.nickname}>
                        <span className="candidate-avatar">👤</span>
                        <span className="candidate-name">{p.nickname || "플레이어"}</span>
                        <span className="candidate-mark">{voteTarget === p.nickname ? "✓" : "+"}</span>
                      </button>
                    ))}
                  </div>
                  <div className="vote-progress">
                    <div><span>투표 진행</span><strong>{voteCount}/{voteTotal || room.players?.length || 0}</strong></div>
                    <div className="vote-progress-track"><span style={{ width: `${Math.min(100, ((voteCount || 0) / (voteTotal || room.players?.length || 1)) * 100)}%` }} /></div>
                  </div>
                  <button className="vote-submit" onClick={() => void vote()} disabled={busy || !voteTarget || voteDone}>{voteDone ? "투표 완료" : "이 플레이어에게 투표하기"}</button>
                </div>
                {voteDone && !voteComplete && <p className="vote-waiting">✓ 투표가 접수됐어요. 다른 참가자의 선택을 기다리는 중...</p>}
                {voteComplete && (
                  <div className="player" style={{ marginTop: 12, padding: 14 }}>
                    <h3>🗳️ 투표 결과 공개</h3>
                    {voteDetails.map((v, i) => <p key={i}>{v.voter} → <b>{v.target}</b></p>)}
                  </div>
                )}
                {voteComplete && impostorCaught && <p>임포스터가 지목됐어요! 마지막 추측을 기다리는 중...</p>}
              </>
            )}
          </div>
        )}

        {voteComplete && impostorCaught && card?.is_impostor && !finalResult && (
          <div className="player" style={{ padding: 18 }}>
            <h3>마지막 기회!</h3>
            <p>선수 이름을 맞히면 임포스터 승리입니다.</p>
            <input value={guess} onChange={e => setGuess(e.target.value)} placeholder="선수 이름 입력" />
            <button onClick={() => void sendGuess()} disabled={busy || !guess.trim()}>최종 추측 제출</button>
          </div>
        )}

        {finalResult && (
          <div className={`player final-result-card ${finalResult.winner === "impostor" ? "impostor-winner" : "players-winner"}`}>
            <div className="final-confetti" aria-hidden="true">✦　✧　⚽　✧　✦</div>
            <span className="final-overline">FULL TIME · ROUND RESULT</span>
            <div className="final-trophy">{finalResult.winner === "impostor" ? "🕵️" : "🏆"}</div>
            <span className="final-status">{finalResult.winner === "impostor" ? "IMPOSTER TAKES THE WIN" : "TEAM PLAYERS TAKE THE WIN"}</span>
            <h2>{finalResult.winner === "impostor" ? "임포스터 승리!" : "일반 참가자 승리!"}</h2>
            <p className="final-subtitle">{finalResult.winner === "impostor" ? "완벽하게 정체를 숨기고 마지막까지 살아남았습니다." : "진짜 축구 지식으로 임포스터를 찾아냈습니다!"}</p>
            <div className="final-player-panel">
              <span className="final-section-label">THE SECRET PLAYER</span>
              {(finalResult.secret_player_image_url||commonsPhoto) ? (
                <img className="player-photo result-photo final-player-photo" src={finalResult.secret_player_image_url||commonsPhoto} alt={playerDisplayName(finalResult.secret_player)} loading="lazy" referrerPolicy="no-referrer" />
              ) : (
                <div className="final-photo-placeholder">⚽</div>
              )}
              <h3>{playerDisplayName(finalResult.secret_player)}</h3>
              <span className="final-answer-caption">이번 라운드의 정답 선수</span>
            </div>
            {scoreboard && (card?.round_number||0)>=3 && (
              <div className="player" style={{marginTop:14,padding:14}}>
                <h3>🏆 최종 순위 · 3 ROUND</h3>
                {scoreboard.players.map((p,i)=>(
                  <div key={p.player_id} className="player" style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:8,border:p.last_place?"1px solid #ff7777":undefined}}>
                    <span>{i+1}. {p.nickname} {p.last_place?"😵 꼴찌":""}</span>
                    <strong>{p.score}점</strong>
                  </div>
                ))}
                <p style={{fontSize:11,color:"#91a096"}}>정답 투표 +2점 · 임포스터 승리 +2점</p>
              </div>
            )}
            <div className="final-impostor-line">
              <span>🕵️ 임포스터</span>
              <strong>{finalResult.impostor_nickname || "확인 불가"}</strong>
            </div>
            {(card?.round_number||1)<3 ? (room.is_host ? (
              <button className="final-next-button" onClick={() => void startRound()} disabled={busy}>⚽ 다음 라운드 시작</button>
            ) : (
              <p className="final-waiting">방장이 다음 라운드를 시작할 때까지 기다려 주세요.</p>
            )) : <p className="final-waiting">3라운드가 모두 끝났습니다. 최종 순위를 확인하세요!</p>}
          </div>
        )}

        <div className="participants-section">
          <h3>참가자</h3>
          <div className="participant-grid">
            {(room.players || []).map((p, i) => (
              <div className="player participant-card" key={p.id || i} style={{ border: room.my_player_id === p.id ? "2px solid #c5ff36" : undefined }}>
                <span>{i + 1}. 👤 {p.nickname || "플레이어"} {p.is_host ? "👑" : ""} {room.my_player_id === p.id && <b style={{ color: "#c5ff36", marginLeft: 5 }}>나</b>}</span>
                {room.is_host && !p.is_host && room.status === "waiting" && p.id && (
                  <button className="alt" style={{ width: "auto", padding: "6px 9px", margin: 0 }} disabled={busy} onClick={() => void kickPlayer(p.id!, p.nickname || "플레이어")}>퇴장</button>
                )}
              </div>
            ))}
          </div>
          <button className="alt refresh-players" onClick={() => void refresh()}>참가자 새로고침</button>
        </div>

        {card && (
          <div className="room-bottom">
            <div className="room-top">
              <small>ROOM CODE</small>
              <div className="room-actions">
                <button className="room-code" onClick={() => navigator.clipboard?.writeText(code)} title="초대 코드 복사">{code} <span>▢</span></button>
                <button className="alt leave-button" onClick={() => void leaveRoom()} disabled={busy}>방 나가기</button>
              </div>
            </div>
          </div>
        )}
      </section>
    )}

    <p className="status">{msg}</p>
    <footer>BUILT FOR FOOTBALL FANS · 2026<br /><a href="https://commons.wikimedia.org/wiki/File:Cristiano_Ronaldo_(L),_Lionel_Messi_(R)_–_Portugal_vs._Argentina,_9th_February_2011_(1).jpg" target="_blank" rel="noreferrer" style={{ color: "#819487", textDecoration: "underline", fontSize: 9 }}>Background photo: Fanny Schertzer · Wikimedia Commons · CC BY 3.0</a></footer>
  </main>
);
}
