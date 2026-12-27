// Eyes on You 피드백 폼을 만드는 스크립트(Google Apps Script).
//
// 쓰는 법은 feedback_form.md 에 있습니다. script.google.com 에 붙여 넣고 makeForms 를 실행하면
// 한국어판과 영문판이 내 드라이브에 하나씩 생기고, 실행 기록에 답하는 주소와 고치는 주소가 찍힙니다.
// 이미 받아 둔 예전 폼과 그 답은 건드리지 않습니다.

var KO = {
  title: 'Eyes on You 플레이 피드백',
  about: '문항은 열 개이고, 꼭 골라야 하는 것은 세 개뿐입니다. 나머지는 건너뛰셔도 됩니다.\n' +
    '이메일 주소는 받지 않습니다. 끝까지 하지 않으셨어도 괜찮습니다.',
  thanks: '고맙습니다. 적어 주신 것은 다음 업데이트를 정할 때 하나씩 읽습니다.',
  far: ['어디까지 해 보셨나요?', ['튜토리얼까지', '1막', '2막', '3막', '4막', '5막', '결말을 한 번 봤다', '결말을 여러 개 봤다']],
  quit: ['도중에 그만두셨다면 까닭이 무엇인가요? 끝까지 하셨으면 건너뛰어 주세요.',
    ['어려워서', '쉬워서 심심해서', '무엇을 해야 하는지 몰라서', '조작이 불편해서', '느려지거나 멈춰서', '시간이 없어서']],
  with: ['무엇으로 하셨나요?', ['키보드와 마우스', '키보드만', '게임패드', '스마트폰', '태블릿']],
  fun: ['얼마나 재미있었나요?', '재미없었다', '아주 재미있었다'],
  hard: ['얼마나 어려웠나요? 3이 알맞은 것입니다.', '너무 쉬웠다', '너무 어려웠다'],
  stuck: ['막히거나 답답했던 곳을 모두 골라 주세요.',
    ['점프와 발판', '적과 싸우기', '3막의 보스 SENTINEL', '마지막 보스', '불 꺼진 방', '케이블과 접속함', '갈 곳이나 스킬 고르기', '없었다']],
  device: ['1막과 2막의 끝에서 장치를 VEIL에게 맡기셨나요, 끊으셨나요?',
    ['둘 다 맡겼다', '둘 다 끊었다', '하나씩 다르게 했다', '무엇을 고르는 것인지 몰랐다', '거기까지 가지 못했다']],
  veil: ['VEIL이 하는 말은 어땠나요?', ['너무 많았다', '알맞았다', '더 알려 주었으면 했다', '거의 읽지 않았다']],
  look: ['그림과 소리는 어땠나요?', ['그림', '음악', '효과음'], ['아쉬웠다', '괜찮았다', '좋았다']],
  free: ['하고 싶은 말을 자유롭게 적어 주세요.', '가장 기억에 남은 순간이나 고쳤으면 하는 것 하나만 적어 주셔도 큰 도움이 됩니다.']
};

var EN = {
  title: 'Eyes on You: play feedback',
  about: 'There are ten questions, and only three of them are required.\n' +
    'We do not collect e-mail addresses. It is fine if you did not finish the game.',
  thanks: 'Thank you. Every answer gets read before the next update.',
  far: ['How far did you get?', ['The tutorial', 'Act 1', 'Act 2', 'Act 3', 'Act 4', 'Act 5', 'I saw one ending', 'I saw several endings']],
  quit: ['If you stopped before the end, why? Skip this if you finished.',
    ['It was too hard', 'It was too easy', 'I did not know what to do', 'The controls felt bad', 'It ran slowly or froze', 'I ran out of time']],
  with: ['What did you play with?', ['Keyboard and mouse', 'Keyboard only', 'Gamepad', 'Phone', 'Tablet']],
  fun: ['How much fun was it?', 'Not fun', 'A lot of fun'],
  hard: ['How hard was it? 3 means just right.', 'Far too easy', 'Far too hard'],
  stuck: ['Where did you get stuck or frustrated? Pick all that apply.',
    ['Jumping and platforms', 'Fighting enemies', 'SENTINEL, the boss of act 3', 'The final boss', 'The dark rooms', 'Cables and junction boxes', 'Choosing a route or a skill', 'Nowhere']],
  device: ['At the end of acts 1 and 2, did you leave the device to VEIL or cut it off?',
    ['Left both to VEIL', 'Cut both', 'One of each', 'I did not understand the choice', 'I did not get that far']],
  veil: ['How did you find the things VEIL says?', ['Too much talking', 'About right', 'I wanted more help', 'I hardly read them']],
  look: ['How were the graphics and the sound?', ['Graphics', 'Music', 'Sound effects'], ['Weak', 'Fine', 'Good']],
  free: ['Anything else you want to tell us?', 'Even one thing helps: the moment you remember best, or one thing you would change.']
};

function makeForms() {
  [KO, EN].forEach(function (t) {
    var f = make(t);
    Logger.log(t.title + '\n  답하는 주소: ' + f.getPublishedUrl() + '\n  고치는 주소: ' + f.getEditUrl());
  });
}

function make(t) {
  var f = FormApp.create(t.title, true);     // 둘째 값은 만들자마자 답을 받게 한다는 뜻이다
  f.setDescription(t.about).setConfirmationMessage(t.thanks);
  f.setCollectEmail(false);
  f.setProgressBar(false);
  f.setAllowResponseEdits(false);
  pick(f, t.far).setRequired(true);
  many(f, t.quit);
  many(f, t.with, false);
  scale(f, t.fun).setRequired(true);
  scale(f, t.hard).setRequired(true);
  many(f, t.stuck);
  pick(f, t.device);
  pick(f, t.veil);
  f.addGridItem().setTitle(t.look[0]).setRows(t.look[1]).setColumns(t.look[2]);
  f.addParagraphTextItem().setTitle(t.free[0]).setHelpText(t.free[1]);
  return f;
}

function pick(f, q) {
  return f.addMultipleChoiceItem().setTitle(q[0]).setChoiceValues(q[1]);
}

function many(f, q, other) {
  return f.addCheckboxItem().setTitle(q[0]).setChoiceValues(q[1]).showOtherOption(other !== false);
}

function scale(f, q) {
  return f.addScaleItem().setTitle(q[0]).setBounds(1, 5).setLabels(q[1], q[2]);
}
