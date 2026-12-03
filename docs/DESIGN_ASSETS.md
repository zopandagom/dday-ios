# 디자인 에셋 (ChatGPT 이미지)

프로젝트 소유 문서다. 앱 화면의 그림(SF Symbol·코드로 그린 도형·자리 표시 에셋)을 사용자가 ChatGPT 로 만든 이미지로 바꾸기 위한 목록과 프롬프트다. 이미지를 받으면 이 목록대로 에셋을 넣고 코드를 바꾼다. 바꾼 뒤의 규칙(에셋 이름을 정하는 곳, 크기, 다크 모드)은 PRODUCT §2 "디자인 에셋" 행에 쓴다.

## 1. 스타일: 펠트 공예 사진
손으로 만든 펠트·색종이 오브젝트를 찍은 사진처럼 만든다 (부드러운 자연광, 펠트 털, 바느질 자국). 2026-12-01 화풍 시험에서 소프트 3D 클레이·수채 손그림·펠트 공예 사진 중 사용자가 골랐다.
- 고른 이유: 처음 시안(납작한 면·일정한 외곽선의 스티커)은 코드로 그린 벡터와 차이가 없었다. 원인은 프롬프트가 "flat shading, outline, simple, hex 팔레트만"을 요구한 것이라, 재질·조명·질감을 말하고 색은 이름으로 방향만 준다.
- 작은 크기: 시험 케이크를 180·120·60·42px 로 줄여 보니 60px 이하에서는 펠트 질감이 거의 사라지지만 형태는 또렷했다 (클레이와 비슷하게 보인다). 그래서 작은 아이콘도 같은 스타일로 하고, 모양을 단순하게 요구한다.
- 앱 아이콘도 같은 스타일이다 (앱을 열었을 때 같은 세계로 보이게). 아이콘만 펠트 배경으로 정사각형을 꽉 채운다 (§3 묶음 1).

## 2. 범위
| 묶음 | 내용 | 바꾸는 방법 | 진행 |
|---|---|---|---|
| A. 자리 표시 에셋 | 앱 아이콘, 폴더 아이콘 12개 + 미분류, 카드 기본 배경 6개, 일러스트 4개 | 같은 이름 그대로 그림만 바꾼다 (폴더 아이콘은 템플릿 → 컬러로 바뀌어 그리는 코드도 바꾼다) | PR① 완료 |
| B. 화면 아이콘 | 화면에 직접 쓰는 SF Symbol (툴바·약속 줄·빈 화면·오류·사진·체크·삭제·행 화살표) | 새 에셋 이름을 만들고 `Image(systemName:)` 을 에셋으로 바꾼다 | PR① 완료 |
| C. 도형 | 칩 캡슐, 강조 버튼 캡슐, 폴더 색 원, 아이콘 칸 원, 장 표시 점 | 흰 펠트 모양 두 개(캡슐·원)를 받아, 색별·다크용은 구현 때 팔레트 값(PRODUCT §2 "디자인 팔레트")으로 칠해 만든다. 캡슐은 가로로 늘려 쓴다 (높이에 비례한 세 조각: 양 끝 반원, 가운데 늘이기) | PR② 완료 |
| D. 폴더 확장 | 폴더 아이콘 12개 추가(친구·병원·시험 등, 24종), 폴더 색 15개 추가(20색)에 맞춘 카드 배경 15개 | 묶음 4 를 받아 새 키·에셋을 더한다 (A2·A3 와 같은 준비) | 완료 |
| E. 달력 | 달력 보기의 홈 툴바 달력 아이콘, 이전 달 화살표, 기념일 표시 아이콘 2개(N주년·100일 단위), 빈 날 일러스트, 그리드 종이 질감 | 처음에는 기존 펠트 에셋으로 만든 같은 이름·같은 크기의 자리 표시본으로 개발하고, 묶음 5 를 받아 같은 이름 그대로 그림만 바꿨다 (아이콘·일러스트는 B 처럼 배경을 지우고, 종이는 C 처럼 흰 무채색으로 넣어 실행 중 카드색을 곱해 칠한다) | 완료 |
| F. 달력 후속 | 연월 창 화살표, 음력 보기 토글, [오늘] 아이콘 | E 와 같이 자리 표시본으로 먼저 개발하고, 묶음 6 을 받아 같은 이름 그대로 그림만 바꿨다 | 완료 |
| G. 공유 | 디데이 상세 툴바 [공유] 아이콘 | 묶음 7 을 받아 E 와 같은 준비로 새 이름에 넣었다 (자리 표시본 단계 없음) | 완료 |

바꾸지 않는 것:
- 시스템이 그리는 것: 내비게이션 뒤로 가기 화살표, 메뉴, 알림창·확인 대화상자, 날짜 선택기, 권한 프롬프트. 앱이 바꿀 수 없다.
- 카드·상세 사진의 둥근 모서리 자르기와 카드 아래쪽(큰 글자에서는 카드 전체, 조건은 PRODUCT §2 홈 카드 행) 어두운 그라데이션. 그림이 아니라 사진을 자르는 틀과 흰 글자를 읽게 하는 장치다.

## 3. 만드는 방법
§4 의 묶음 프롬프트 세 개를 **그대로 복사해** ChatGPT 에 붙여 넣는다. 고칠 곳은 없다.
1. 새 대화에서 묶음 1 을 붙여 넣는다. 묶음 2·3 은 **같은 대화에서 이어서** 붙여 넣는다 (앞 묶음의 그림을 기준으로 재질·조명을 맞춘다).
2. 묶음마다 다 만들면 ChatGPT 가 파일 이름을 붙인 ZIP(`dday-assets-1.zip` 등)을 준다. ZIP 을 만들지 못하면 그림마다 파일 이름을 캡션으로 달아 주므로 그 이름으로 저장한다.
3. 중간에 멈추면 `continue` 라고 보낸다 (프롬프트가 멈춘 곳 다음 파일 이름을 알려 달라고 시킨다).
4. 세 묶음의 파일을 한 폴더에 모아 경로를 알려 준다.

묶음 4~7 은 나중에 더한 묶음이라 위 순서와 따로, 각 묶음 머리의 안내대로 새 대화에서 기존 원본을 첨부해 한 번에 만든다 (ZIP 이름 `dday-assets-4.zip`~`dday-assets-7.zip`).

**배경은 ChatGPT 에 투명으로 요청하지 않는다.** 첫 시안에서 투명 배경 그림의 가장자리에 흰 부스러기가 남았다. 앱 위에 올릴 그림(폴더 아이콘·화면 아이콘·일러스트·도형)은 밝은 회색(#EEEEEE) 단색 배경으로 받고, 구현 때 배경을 지운다 (맥의 Vision 피사체 분리 등, 품질은 실행해 보고 정한다). 앱에 넣을 크기로 줄이기도 구현 때 한다 (아이콘은 3x 한 장, 크기는 PRODUCT §2 "디자인 에셋").

한 번에 만들 수 있는 장수, ChatGPT 의 Python 이 만든 이미지를 읽어 ZIP 으로 묶을 수 있는지는 직접 확인하지 못했다. 그래서 프롬프트에 캡션으로 대신하는 방법을 함께 넣었다.

## 4. 붙여 넣을 프롬프트

### 묶음 1 — 앱 아이콘·일러스트·카드 배경 (13장)
```
You are making image assets for an iOS app called "D-day", a cute pastel D-day counter for Korean women in their teens and twenties ("dakku" diary-decorating mood). Generate the images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE (keep it identical across the whole set):
A real photograph of handmade craft objects made of soft wool felt and colored paper. Visible felt fibers, neat hand stitching along the edges, slightly imperfect handmade shapes, soft natural window light from the top left, gentle realistic shading. Sharp focus on the whole object (no blur, no shallow depth of field). Clean, calm product-photo look. Colors: soft pastel blush pink, lavender, peach, mint, butter yellow and cream, with natural light and shadow variation. It must NOT look like flat vector clip art: no flat color fills, no uniform outlines. No text, letters, numbers or watermark anywhere.

BACKGROUND RULES:
- "gray" = a plain seamless light gray (#EEEEEE) studio background, nothing else in the frame, the object fully inside the frame with an even margin, only a soft contact shadow directly under the object.
- "full" = the whole canvas is the scene itself, edge to edge.

ITEMS (filename | size | background | content):
1. AppIcon.png | 1024x1024 | full | iOS app icon, square, do not draw rounded corners (iOS rounds them). One felt calendar page with two felt rings on top and a small stitched felt heart on the page, filling about 75% of the canvas, centered, on a cream felt background that fills the whole square. Strong contrast between the calendar and the background, simple bold silhouette that stays clear when shrunk to 60 points. Even soft light, no shadow touching the edges.
2. AppIcon-Dark.png | 1024x1024 | full | The same icon as item 1 (same calendar, same pose, same size), placed on a deep plum (#1E1A22) felt background, light slightly dimmer.
3. AppIcon-Tinted.png | 1024x1024 | full | The same icon as item 1 as a black-and-white photograph: light gray calendar on a near-black background, strong light-dark contrast, no color at all.
4. OnboardingDDays.png | 1024x1024 | gray | Illustration: two overlapping felt D-day cards, one with a tiny felt photo of a flower and a small stitched heart, and a small felt calendar page beside them.
5. OnboardingFolders.png | 1024x1024 | gray | Illustration: three felt folders (pink, mint, lavender) standing together with tiny felt icons on them (cake, house, heart), and a small felt padlock with a heart.
6. OnboardingNotifications.png | 1024x1024 | gray | Illustration: a cheerful butter-yellow felt bell with a sewn smiling face, rosy cheeks and a pink felt ribbon, next to a small felt calendar page with a lavender top and a stitched heart.
7. HomeEmptyIllustration.png | 1024x1024 | gray | Illustration: an empty felt calendar page with a big stitched felt plus sign on it and a tiny felt sparkle beside it, inviting the user to add something.
8. FolderBackgroundBlushPink.png | 1536x1024 | full | Top-down photo of blush pink handmade paper with felt texture, with about six tiny stitched felt hearts (pastel pink, lavender, butter, mint, peach) placed only along the top quarter. The rest, especially the bottom third, is calm empty paper (white text will sit there).
9. FolderBackgroundLavender.png | 1536x1024 | full | Same composition as item 8 on lavender handmade paper, with tiny stitched felt stars along the top quarter.
10. FolderBackgroundPeach.png | 1536x1024 | full | Same composition as item 8 on peach handmade paper, with tiny felt cake slices and confetti along the top quarter.
11. FolderBackgroundMint.png | 1536x1024 | full | Same composition as item 8 on mint handmade paper, with tiny felt leaves along the top quarter.
12. FolderBackgroundButter.png | 1536x1024 | full | Same composition as item 8 on butter yellow handmade paper, with tiny felt sparkles along the top quarter.
13. DefaultCardBackground.png | 1536x1024 | full | Same composition as item 8 on handmade paper that softly blends from blush pink (left) to lavender (right), with tiny felt hearts and stars along the top quarter.

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. AppIcon.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as an RGB PNG with no alpha channel, put them in one ZIP named dday-assets-1.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

### 묶음 2 — 폴더 아이콘 (13장)
```
Continue making image assets for the same "D-day" app. Use exactly the same handmade felt craft photo style, light and colors as the previous images in this chat. Generate the images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE:
A real photograph of one handmade object made of soft wool felt and colored paper. Visible felt fibers, neat hand stitching, soft natural window light from the top left, gentle realistic shading, sharp focus (no blur). Colors: soft pastel blush pink, lavender, peach, mint, butter yellow and cream. Not flat vector clip art. No text, letters, numbers or watermark.
These are small app icons: one single object, front view, simple bold silhouette with few details, centered and filling about 80% of the canvas, so it is still readable when shrunk to 14 points.

ALL ITEMS: 1024x1024, a plain seamless light gray (#EEEEEE) studio background, nothing else in the frame, the object fully inside the frame with an even margin, only a soft contact shadow directly under the object.

ITEMS (filename | content):
1. FolderIconCake.png | a small felt birthday cake with one candle
2. FolderIconHouse.png | a cozy little felt house with a heart-shaped window
3. FolderIconHeart.png | a puffy stitched felt heart
4. FolderIconStar.png | a chubby stitched felt star
5. FolderIconGift.png | a felt gift box with a ribbon bow
6. FolderIconAirplane.png | a small felt airplane
7. FolderIconBook.png | a closed felt book
8. FolderIconBriefcase.png | a small felt briefcase
9. FolderIconGraduationCap.png | a felt graduation cap with a tassel
10. FolderIconMusicNote.png | a felt music note
11. FolderIconPawprint.png | a felt pet paw print
12. FolderIconSparkles.png | felt sparkles (one big four-point star and two small ones)
13. FolderIconUnfiled.png | an empty little felt storage tray

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. FolderIconCake.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as an RGB PNG, put them in one ZIP named dday-assets-2.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

### 묶음 3 — 화면 아이콘·도형 (15장)
```
Continue making image assets for the same "D-day" app. Use exactly the same handmade felt craft photo style, light and colors as the previous images in this chat. Generate the images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE:
A real photograph of one handmade object made of soft wool felt and colored paper. Visible felt fibers, neat hand stitching, soft natural window light from the top left, gentle realistic shading, sharp focus (no blur). Colors: soft pastel blush pink, lavender, peach, mint, butter yellow and cream. Not flat vector clip art. No text, letters, numbers or watermark.
These are small app icons: one single object, front view, simple bold silhouette with few details, centered and filling about 80% of the canvas, so it is still readable when shrunk to 20 points.

ALL ITEMS: 1024x1024, a plain seamless light gray (#EEEEEE) studio background, nothing else in the frame, the object fully inside the frame with an even margin, only a soft contact shadow directly under the object.

ITEMS (filename | content):
1. IconInfo.png | a round felt badge with an "i" made of a felt dot and a short felt bar sewn on it (shapes, not a font letter)
2. IconFolderManage.png | a pastel felt folder
3. IconAdd.png | a chunky stitched felt plus sign
4. IconHeart.png | a small felt heart, tilted slightly, different from a plain front-facing heart
5. IconPhone.png | a small felt smartphone with a tiny stitched heart on the screen
6. IconLock.png | a small felt padlock with a heart-shaped keyhole
7. IconLoadError.png | a small sad felt cloud with a sewn frowning face and a tiny felt raindrop
8. IconFilterEmpty.png | a small empty felt box, slightly open
9. IconPhotoPlaceholder.png | a small felt photo frame with a felt mountain and sun inside
10. IconPhotoAdd.png | a small stack of two felt photos with a tiny felt plus
11. IconCheck.png | a chunky stitched felt check mark
12. IconTrash.png | a small felt trash can
13. IconChevron.png | a small rounded felt arrow pointing right
14. ShapeCapsule.png | a plain horizontal capsule (pill) shape cut from white felt with stitching along the edge, no icon and no decoration, width about 3 times the height
15. ShapeCircle.png | a plain circle cut from white felt with stitching along the edge, no icon and no decoration

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. IconInfo.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as an RGB PNG, put them in one ZIP named dday-assets-3.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

### 묶음 4 — 폴더 아이콘 12개·폴더 배경 15개 추가 (27장)
폴더 아이콘 12 → 24종(친구 포함), 폴더 색 5 → 20색 확장용이다. 새 대화에서 쓰므로, 붙여 넣을 때 앞서 받은 원본 `FolderIconCake.png`·`FolderBackgroundPeach.png` 두 장을 **함께 첨부**해 재질·조명을 맞춘다.
```
You are making image assets for an iOS app called "D-day", a cute pastel D-day counter for Korean women in their teens and twenties ("dakku" diary-decorating mood). I attached two images from the existing set: FolderIconCake.png (an icon) and FolderBackgroundPeach.png (a card background). Match their material, lighting, colors, framing and level of detail exactly, so the new images look like the same set.
Generate the 27 images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE (identical across the whole set):
A real photograph of handmade craft objects made of soft wool felt and colored paper. Visible felt fibers, neat hand stitching along the edges, slightly imperfect handmade shapes, soft natural window light from the top left, gentle realistic shading. Sharp focus on everything (no blur, no shallow depth of field). Clean, calm product-photo look. It must NOT look like flat vector clip art: no flat color fills, no uniform outlines. No text, letters, numbers or watermark anywhere.

PART A - FOLDER ICONS (items 1-12)
- 1024x1024, a plain seamless light gray (#EEEEEE) studio background, nothing else in the frame, the object fully inside the frame with an even margin, only a soft contact shadow directly under the object.
- Small app icons: one single object (or one tight group), front view, simple bold silhouette with few details, centered and filling about 80% of the canvas, still readable when shrunk to 14 points.
- Colors: soft pastel blush pink, lavender, peach, mint, butter yellow, sky blue and cream. Never use a red cross.

ITEMS (filename | content):
1. FolderIconFriends.png | two round felt smiley faces side by side, cheeks touching, one pink and one sky blue, tiny stitched smiles and rosy cheeks
2. FolderIconHospital.png | a small felt medical bag with a cream plus sign sewn on the front (pastel pink bag, not red)
3. FolderIconExam.png | a felt test paper with three short stitched lines and a check mark, with a small felt pencil lying across it
4. FolderIconRing.png | a felt ring with one big puffy gem on top
5. FolderIconBabyBottle.png | a small felt baby bottle with a nipple cap
6. FolderIconDumbbell.png | a small felt dumbbell
7. FolderIconTicket.png | a felt admission ticket with notched edges and a tiny stitched star (no text)
8. FolderIconPiggyBank.png | a chubby felt piggy bank with a coin slot
9. FolderIconCoffee.png | a felt coffee cup with a small heart on it and a little steam curl
10. FolderIconCamera.png | a small felt instant camera
11. FolderIconFlower.png | one felt flower with five round petals and a short stem with a leaf
12. FolderIconCar.png | a small rounded felt car, side view

PART B - FOLDER CARD BACKGROUNDS (items 13-27)
- 1536x1024 landscape, the whole canvas is the scene itself, edge to edge.
- Same composition as the attached FolderBackgroundPeach.png: top-down photo of handmade paper in the given color with felt texture, with about six tiny stitched felt decorations placed only along the top quarter. The rest, especially the bottom third, is calm empty paper (white text will sit there).
- The paper color must clearly read as the given color (the hex is a target for the overall paper tone; keep natural light and texture variation). The tiny decorations use soft pastel colors that look nice on that paper.

ITEMS (filename | paper color | tiny decorations along the top quarter):
13. FolderBackgroundCoral.png | coral #FFA8A0 | tiny felt shells and starfish
14. FolderBackgroundRose.png | dusty rose #F4B6C2 | tiny felt roses
15. FolderBackgroundCherryBlossom.png | pale cherry blossom pink #FFD1DC | tiny felt cherry blossom petals
16. FolderBackgroundMauve.png | mauve #E2B4D2 | tiny felt ribbons and bows
17. FolderBackgroundLilac.png | lilac #E0C3F5 | tiny felt butterflies
18. FolderBackgroundPeriwinkle.png | periwinkle #B8C4FF | tiny felt crescent moons and dots
19. FolderBackgroundSkyBlue.png | sky blue #A8D8FF | tiny felt clouds and smiley faces
20. FolderBackgroundPowderBlue.png | powder blue #C8E4F2 | tiny felt snowflakes
21. FolderBackgroundAqua.png | aqua #A0E7E5 | tiny felt water drops and bubbles
22. FolderBackgroundSage.png | sage green #C5DCB5 | tiny felt sprigs and leaves
23. FolderBackgroundPistachio.png | pistachio green #D4EDA2 | tiny felt four-leaf clovers
24. FolderBackgroundTangerine.png | tangerine #FFB98A | tiny felt orange slices
25. FolderBackgroundCream.png | cream #F5E6CC | tiny felt buttons and stitched dots
26. FolderBackgroundLatte.png | latte beige #DCC3A8 | tiny felt coffee beans and cookies
27. FolderBackgroundCloud.png | soft cloud gray #DCD6E2 | tiny felt raindrops and small rainbows

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. FolderIconFriends.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as an RGB PNG with no alpha channel, put them in one ZIP named dday-assets-4.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

### 묶음 5 — 달력 (6장)
달력 보기(§5 "E. 달력")용이다. 자리 표시본으로 먼저 개발했고, 받은 6장으로 같은 이름 그대로 바꿨다(§6 "묶음 5"). 새 대화에서 쓰므로, 붙여 넣을 때 앞서 받은 원본 `FolderIconCake.png`(`~/Downloads/dday-assets-1`)와 `IconChevron.png`(원본이 없으면 레포의 `Projects/Shared/DesignSystem/Sources/Assets.xcassets/Icons/IconChevron.imageset/IconChevron.png`) 두 장을 **함께 첨부**해 재질·조명을 맞춘다. 프롬프트 한 번으로 6장을 모두 만들고, 파일 이름은 프롬프트가 정한다.
```
You are making image assets for an iOS app called "D-day", a cute pastel D-day counter for Korean women in their teens and twenties ("dakku" diary-decorating mood). I attached two images from the existing set: FolderIconCake.png and IconChevron.png. Match their material, lighting, colors, framing and level of detail exactly, so the new images look like the same set.
Generate the 6 images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE (identical across the whole set):
A real photograph of handmade craft objects made of soft wool felt and colored paper. Visible felt fibers, neat hand stitching along the edges, slightly imperfect handmade shapes, soft natural window light from the top left, gentle realistic shading. Sharp focus on everything (no blur, no shallow depth of field). Clean, calm product-photo look. Colors: soft pastel blush pink, lavender, peach, mint, butter yellow and cream. It must NOT look like flat vector clip art: no flat color fills, no uniform outlines. No text, letters, numbers or watermark anywhere (calendar pages must have no digits and no grid lines).

PART A - ICONS (items 1-5)
- 1024x1024, a plain seamless light gray (#EEEEEE) studio background, nothing else in the frame, the object fully inside the frame with an even margin, only a soft contact shadow directly under the object.
- Small app icons: one single object (item 5 may be a small group), front view, simple bold silhouette with few details, centered and filling about 80% of the canvas, still readable when shrunk to 20 points.

ITEMS (filename | content):
1. IconCalendar.png | a small felt desk calendar page with two felt binder rings on top, a lavender top band and a tiny stitched pink heart in the middle of the blank cream page
2. IconChevronLeft.png | a small rounded felt arrow pointing LEFT: the same arrow as the attached IconChevron.png (same color, thickness and stitching) but pointing the other way, light still coming from the top left
3. CalendarMarkerAnniversary.png | a small felt rosette award ribbon: a round pleated butter-yellow badge with a stitched pink heart in the middle and two short pink ribbon tails hanging below
4. CalendarMarkerHundredDays.png | a small felt bouquet of three round pastel flowers (pink, peach, lavender) tied with a mint ribbon bow
5. CalendarEmptyDay.png | a small illustration: a blank felt calendar page with two binder rings, with a sleepy butter-yellow felt crescent moon (sewn closed-eye smile, rosy cheek) leaning on it and two tiny felt stars beside it

PART B - TEXTURE (item 6)
6. CalendarPaper.png | 1024x1024, the whole canvas is the scene itself, edge to edge: a top-down photo of one plain sheet of WHITE wool felt filling the entire frame. Pure white to very light neutral gray only, no color tint at all. Even, flat, soft light across the whole sheet (no vignette, no dark corners, no gradient, no visible light direction), visible fine felt fibers. No stitching, no sheet edges, no objects, no decorations, no shadows.

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. IconCalendar.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as an RGB PNG with no alpha channel, put them in one ZIP named dday-assets-5.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

### 묶음 6 — 달력 후속 (3장)
달력 후속(§5 "F. 달력 후속": 연월 창 화살표·음력 보기 토글·[오늘] 아이콘)용이다. 받기 전에는 기존 에셋으로 만든 같은 이름·같은 크기의 자리 표시본으로 개발했고(묶음 5 와 같은 방식), 받은 3장으로 같은 이름 그대로 바꿨다(§6 "묶음 6"). 원본이 없으면 레포의 `FolderIconCake.png`·`IconChevron.png`(배경을 지운 216px 앱용 파일)를 첨부해도 된다.
새 대화에서, `FolderIconCake.png`(`~/Downloads/dday-assets-1`)와 `IconChevron.png` 를 함께 첨부한다.
```
You are making image assets for an iOS app called "D-day", a cute pastel D-day counter for Korean women in their teens and twenties ("dakku" diary-decorating mood). I attached two images from the existing set: FolderIconCake.png and IconChevron.png. Match their material, lighting, colors, framing and level of detail exactly, so the new images look like the same set.
Generate the 3 images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE (identical across the whole set):
A real photograph of one handmade craft object made of soft wool felt and colored paper. Visible felt fibers, neat hand stitching along the edges, slightly imperfect handmade shapes, soft natural window light from the top left, gentle realistic shading. Sharp focus on everything (no blur, no shallow depth of field). Clean, calm product-photo look. Colors: soft pastel blush pink, lavender, peach, mint, butter yellow and cream. It must NOT look like flat vector clip art: no flat color fills, no uniform outlines. No text, letters, numbers or watermark anywhere.

FRAMING FOR EVERY IMAGE:
- 1024x1024, a plain seamless light gray (#EEEEEE) studio background, nothing else in the frame, the object fully inside the frame with an even margin, only a soft contact shadow directly under the object.
- Small app icons: one single object, front view, simple bold silhouette with few details, centered and filling about 80% of the canvas, still readable when shrunk to 20 points.

ITEMS (filename | content):
1. IconChevronDown.png | a small rounded felt arrow pointing DOWN: the same arrow as the attached IconChevron.png (same color, thickness and stitching) but rotated to point downward, light still coming from the top left
2. IconMoon.png | a chubby butter-yellow felt crescent moon with neat stitching along its edge and one tiny stitched lavender star tucked beside its inner curve, no face
3. IconToday.png | a small felt desk calendar page with two felt binder rings on top, a mint top band, and one round blush-pink felt dot stitched in the middle of the blank cream page (meaning "today"), no digits and no grid lines

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. IconChevronDown.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as an RGB PNG with no alpha channel, put them in one ZIP named dday-assets-6.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

### 묶음 7 — 공유 (1장)
디데이 상세 툴바 [공유](§5 "G. 공유")용이다. 자리 표시본 없이 받은 1장을 새 이름으로 넣었다(§6 "묶음 7").
새 대화에서, 레포의 `IconAdd.png`·`IconChevron.png`(`Projects/Shared/DesignSystem/Sources/Assets.xcassets/Icons/IconAdd.imageset/IconAdd.png`·`IconChevron.imageset/IconChevron.png`, 배경을 지운 216px 앱용 파일)를 함께 첨부한다.
```
You are making image assets for an iOS app called "D-day", a cute pastel D-day counter for Korean women in their teens and twenties ("dakku" diary-decorating mood). I attached two images from the existing set: IconAdd.png and IconChevron.png. Match their material, lighting, colors, framing and level of detail exactly, so the new image looks like the same set.
Generate the 1 image listed below.

STYLE (identical across the whole set):
A real photograph of one handmade craft object made of soft wool felt and colored paper. Visible felt fibers, neat hand stitching along the edges, slightly imperfect handmade shapes, soft natural window light from the top left, gentle realistic shading. Sharp focus on everything (no blur, no shallow depth of field). Clean, calm product-photo look. Colors: soft pastel blush pink, lavender, peach, mint, butter yellow and cream. It must NOT look like flat vector clip art: no flat color fills, no uniform outlines. No text, letters, numbers or watermark anywhere.

FRAMING:
- 1024x1024, a plain seamless light gray (#EEEEEE) studio background, nothing else in the frame, the object fully inside the frame with an even margin, only a soft contact shadow directly under the object.
- Small app icon: one single object, front view, simple bold silhouette with few details, centered and filling about 80% of the canvas, still readable when shrunk to 20 points.

ITEMS (filename | content):
1. IconShare.png | a small cream felt open-top box (tray) seen from the front with a chubby blush-pink felt arrow rising straight UP out of its middle, the arrow neatly stitched, meaning "share", no text

HOW TO DELIVER:
- Under the image, write its exact filename as the caption ("1. IconShare.png").
- When done, use Python to save the generated image with its exact filename as an RGB PNG with no alpha channel, put it in a ZIP named dday-assets-7.zip, and give me the download link. If Python cannot access the generated image, say so and I will save it by the caption.
```

## 5. 목록 (파일 이름 → 쓰는 곳)
프롬프트(§4)에 있는 그림이 앱의 어디에 쓰이는지다. 구현 때 이 표로 에셋을 넣는다. "배경 지움"은 회색 배경으로 받아 구현 때 지우는 그림이다.

### A1. 앱 아이콘 (묶음 1, 1024×1024, 불투명·알파 없음)
| 파일 이름 | 쓰는 곳 |
|---|---|
| `AppIcon` | App `Resources/Assets.xcassets/AppIcon` 라이트 |
| `AppIcon-Dark` | 같은 곳 다크 |
| `AppIcon-Tinted` | 같은 곳 tinted (iOS 가 밝기를 기준으로 다시 칠한다) |

### A2. 폴더 아이콘 (묶음 2, 1024×1024, 배경 지움)
예전에는 글자색으로 칠하는 단색 템플릿이었고, 지금은 원래 색(컬러 사진)으로 폴더 색 원·칩 위에 그대로 올라간다.
| 파일 이름 | 그림 (지금 키) |
|---|---|
| `FolderIconCake` | 케이크 (생일) |
| `FolderIconHouse` | 집 (가족) |
| `FolderIconHeart` | 하트 (연인) |
| `FolderIconStar` | 별 (기타) |
| `FolderIconGift` | 선물 |
| `FolderIconAirplane` | 비행기 |
| `FolderIconBook` | 책 |
| `FolderIconBriefcase` | 서류가방 |
| `FolderIconGraduationCap` | 학사모 |
| `FolderIconMusicNote` | 음표 |
| `FolderIconPawprint` | 발자국 |
| `FolderIconSparkles` | 반짝이 |
| `FolderIconUnfiled` | 미분류 (예전 SF Symbol `tray`) |
| `FolderIconFriends`·`Hospital`·`Exam`·`Ring`·`BabyBottle`·`Dumbbell`·`Ticket`·`PiggyBank`·`Coffee`·`Camera`·`Flower`·`Car` | 묶음 4 로 더한 12개 (키는 `friends`·`hospital`·`exam`·`ring`·`babyBottle`·`dumbbell`·`ticket`·`piggyBank`·`coffee`·`camera`·`flower`·`car`, 친구 기본 폴더는 `friends`) |

### A3. 카드 기본 배경 (묶음 1, 1536×1024 가로, 불투명)
사진이 없는 카드·상세의 배경이다. 카드 아래쪽에 흰 글자(제목·D-day)가 올라가므로 장식은 위쪽 1/4 에만 둔다.
| 파일 이름 | 쓰는 곳 |
|---|---|
| `FolderBackgroundBlushPink`·`Lavender`·`Peach`·`Mint`·`Butter` | 그 색 폴더의 사진 없는 카드·상세 |
| `FolderBackgroundCherryBlossom`·`Rose`·`Coral`·`Tangerine`·`Cream`·`Latte`·`Pistachio`·`Sage`·`Aqua`·`PowderBlue`·`SkyBlue`·`Periwinkle`·`Lilac`·`Mauve`·`Cloud` | 묶음 4 로 더한 15색의 같은 용도 |
| `DefaultCardBackground` | 미분류의 사진 없는 카드·상세 |

### A4. 일러스트 (묶음 1, 1024×1024, 배경 지움)
| 파일 이름 | 쓰는 곳 |
|---|---|
| `OnboardingDDays` | 첫 실행 안내 ①장 (280pt, 큰 글자 AX1~AX5 120pt) |
| `OnboardingFolders` | 첫 실행 안내 ②장 (280pt, 큰 글자 AX1~AX5 120pt) |
| `OnboardingNotifications` | 첫 실행 안내 ③장 (280pt, 큰 글자 AX1~AX5 120pt) |
| `HomeEmptyIllustration` | 홈 빈 화면 (160pt) |

### B. 화면 아이콘 (묶음 3, 1024×1024, 배경 지움)
| 파일 이름 | 예전 (SF Symbol) | 쓰는 곳 |
|---|---|---|
| `IconInfo` | `info.circle` | 홈 툴바 [앱 정보] |
| `IconFolderManage` | `folder` | 홈 툴바 [폴더 관리] |
| `IconAdd` | `plus` | 홈 툴바 [추가], 폴더 관리 [새 폴더] |
| `IconHeart` | `heart`·`heart.fill` | 앱 정보·안내 약속 "무료·광고 없음" |
| `IconPhone` | `iphone` | 앱 정보 약속 "기기 안에만" |
| `IconLock` | `lock`·`lock.fill` | 앱 정보 약속 "서버·로그인 없음", 안내 약속 "기기 안에만" |
| `IconLoadError` | `exclamationmark.triangle` | 홈 불러오기 오류 |
| `IconFilterEmpty` | `tray` | 홈 필터 결과 없음 |
| `IconPhotoPlaceholder` | `photo` | 편집 화면 사진 자리 |
| `IconPhotoAdd` | `photo.on.rectangle` | 편집 화면 [사진 추가]·[사진 바꾸기] |
| `IconCheck` | `checkmark` | 폴더 폼 색 고르기 선택 표시, 기념일 목록 체크 칩(켜짐) |
| `IconTrash` | `trash` | 홈·폴더 관리 밀어서 삭제 |
| `IconChevron` | `chevron.right` | 폴더 관리 목록 행 화살표, 달력 [다음 달], 디데이 상세 [기념일] 행 화살표 |

### C. 도형 (묶음 3, 1024×1024, 배경 지움)
흰 펠트 모양 하나씩만 받아 넣고, 실행 중 팔레트 색을 곱해 칠한다(`colorMultiply`, 펠트 질감은 남는다, 색별·다크용 이미지 없음). 옅은 채우기는 깔린 색 위에 합성한 불투명 토큰(PRODUCT §2 "디자인 팔레트")이다. 캡슐은 높이에 비례한 세 조각(양 끝 반원, 가운데 늘이기)으로 칩·버튼 길이에 맞춘다. 같은 계열 색 위 아이콘 아래에는 카드색 펠트 원을 둔다(폴더 원·고른 아이콘 칸·색 체크·칩. 기념일 목록 체크 칩은 끈 상태에도 빈 원 배지를 둔다, 새 에셋 없음).
| 파일 이름 | 쓰는 곳 |
|---|---|
| `ShapeCapsule` | 홈 필터 칩, 기념일 목록 체크 칩, 강조 버튼(다음·알림 받기·디데이 추가·다시 시도) |
| `ShapeCircle` | 폴더 색 원(26pt·40pt), 아이콘 고르기 칸(44pt), 장 표시 점(8pt), 폴더 원·고른 아이콘 칸·색 체크 배지의 카드색 안쪽 원, 칩 아이콘 배지(18pt). 26pt·44pt·18pt 는 큰 글자에서 커진다 |

### E. 달력 (묶음 5, 1024×1024, 아이콘·일러스트는 배경 지움, 종이는 불투명)
받은 묶음 5 를 아래 "넣는 크기"로 준비해 넣었다(§6 "묶음 5"). `IconCalendar`·`IconChevronLeft` 는 DesignSystem `Icons`(`AppImage.calendar`·`.chevronLeft`), 나머지 넷은 Calendar Feature `Sources/Assets.xcassets`(이름은 `CalendarAsset` 한 곳)에 둔다.
| 파일 이름 | 쓰는 곳 | 넣는 크기 |
|---|---|---|
| `IconCalendar` | 홈 툴바 [달력으로 보기] (24pt) | 216×216 PNG 알파, `3x` |
| `IconChevronLeft` | 달력 [이전 달] (24pt, 큰 글자에서 커진다). `IconChevron` 의 좌우 짝 | 216×216 PNG 알파, `3x` |
| `CalendarMarkerAnniversary` | 달력 고른 날 목록의 N주년 항목 표시 (24pt, 큰 글자에서 커진다) | 216×216 PNG 알파, `3x` |
| `CalendarMarkerHundredDays` | 달력 고른 날 목록의 100일 단위 항목 표시 (24pt, 큰 글자에서 커진다) | 216×216 PNG 알파, `3x` |
| `CalendarEmptyDay` | 달력 고른 날에 디데이가 없을 때 (96pt 고정) | 336×336 PNG 알파, `3x` |
| `CalendarPaper` | 달력 월 그리드 섹션 배경 (흰 무채색, 실행 중 카드색을 곱해 칠한다) | 1024×1024 JPEG 불투명, 단일 스케일 (받은 크기 그대로, 늘리지 않는다) |

### F. 달력 후속 (묶음 6, 1024×1024, 배경 지움)
세 장 모두 DesignSystem `Icons`(`AppImage.chevronDown`·`.moon`·`.today`)에 둔다. 받은 묶음 6 을 E 와 같은 준비(배경·그림자 지움 → 여백 4% 정사각형 → 216×216)로 같은 이름에 넣었다. 받기 전 자리 표시본의 출처는 아래 표 마지막 열이다.
| 파일 이름 | 쓰는 곳 | 넣는 크기 | 자리 표시본 출처 |
|---|---|---|---|
| `IconChevronDown` | 달력 달 제목 옆, 누르면 연월 창 (16pt, 큰 글자에서 커진다). `IconChevron` 의 아래 방향 짝 | 216×216 PNG 알파, `3x` | `IconChevron.png` 를 `sips -r 90`(시계 방향 90°) |
| `IconMoon` | 달력 툴바 [음력 보기] 토글 (24pt 고정) | 216×216 PNG 알파, `3x` | `FolderIconStar.png` 복사 (달 모양 기존 에셋이 없어 가장 가까운 밤하늘 모양) |
| `IconToday` | 달력 툴바 [오늘] (24pt 고정, 접근성 라벨 "오늘") | 216×216 PNG 알파, `3x` | `IconCalendar.png` 복사 |

### G. 공유 (묶음 7, 1024×1024, 배경 지움)
DesignSystem `Icons`(`AppImage.share`)에 둔다. 자리 표시본 단계 없이 받은 그림을 F 와 같은 준비로 넣었다.
| 파일 이름 | 쓰는 곳 | 넣는 크기 |
|---|---|---|
| `IconShare` | 디데이 상세 툴바 [공유] (24pt `AppImage.toolbarSide`, 접근성 라벨 "공유") | 216×216 PNG 알파, `3x` |

## 6. 구현 때 확인할 것 (이미지를 받은 뒤)
문서만 보고 정하지 않고 시뮬레이터·실제 처리로 실행해 본 값으로 정한다.
- 받은 파일: 41장이 모두 있는지, 크기가 맞는지, 앱 아이콘에 알파가 없는지(있으면 없애고 넣는다, PRODUCT §2 "디자인 에셋"), 앱 아이콘에 둥근 모서리나 글자가 그려졌으면 다시 받는다.
- 배경 지우기: 펠트 털의 보송한 가장자리와 바닥 그림자가 라이트·다크 배경 위에서 깔끔한지. 그림자를 남길지 지울지, 품질이 부족하면 프롬프트를 바꿔 다시 받을지 정한다.
  - 결과 (PR①): 배경을 지우고 바닥 그림자도 지운 준비본을 넣었다. 넣은 크기는 폴더·작은 화면 아이콘 216×216·큰 화면 아이콘 336×336(`3x` 한 장), 일러스트 840 이하·480, 배경 1200×800 JPEG, 앱 아이콘 1024 원본 그대로 (PRODUCT §2 "디자인 에셋").
- 작은 크기: 칩 아이콘 14pt, 장 표시 점 8pt, 툴바 아이콘에서 알아볼 수 있는지. 안 되면 그 크기용 그림을 따로 받는다.
  - 결과 (PR①): 칩 아이콘 14pt·툴바 24pt 는 기본 글자 크기에서 알아볼 수 있어 따로 받지 않았다. 장 표시 점은 PR② 에서 본다.
  - 결과 (PR②): 장 표시 점 8pt(24px)는 둥근 점으로 보이고 질감은 거의 안 보인다(§1 의 60px 이하 관찰과 같다). 따로 받지 않았다.
- 도형 칠하기: 흰 펠트 모양을 팔레트 색으로 칠했을 때 질감이 남고 색이 팔레트와 맞는지, 캡슐 늘이기가 펠트 바느질 무늬를 어색하게 늘리지 않는지, 글자 크기 설정(Dynamic Type)·동작 줄이기(`appSelectionScale`·`.appPressable`)와 함께 깨지지 않는지.
  - 결과 (PR②): 원본은 펠트가 배경과 밝기·채도가 비슷해(펠트 안쪽 채도 중앙값 6~10) 채도·밝기 키로 못 따고 Vision 피사체 분리 마스크만 썼다. 무채색으로 바꾸고 펠트 안쪽 밝기 중앙값을 0.98 로 맞췄다(팔레트 9색과 ΔE76 1.7~2.1, 바느질 보임). 손으로 만든 펠트라 캡슐 양 끝 근처의 털 가장자리가 가운데보다 2~3px 아래로 내려와, 짧은 칩(양 끝은 높이 비례로 크고 가운데는 줄어든다)에서 아래 가장자리 가운데가 들어가 보였다(사용자 실기기 관찰). 그래서 두 도형 모두 알파를 반듯한 캡슐·원(가운데 정렬, 네 변 여백 같음)까지의 거리에 원본 가장자리의 평균 털 단면을 입혀 다시 만들고, 색은 원본을 쓴다(다시 받지 않음). `colorMultiply` 는 sRGB 값 곱이다. 늘이기는 고정 끝(`resizable(capInsets:)`)이면 칩 높이에서 끝이 납작해지고 가운데 타일은 이음매가 보여 높이 비례 세 조각을 골랐다(화면 폭 버튼에서 바느질 점선이 길어지지만 어색하지 않다). 같은 계열 색 위 아이콘이 묻혀서(ΔE 3~6) 아이콘 아래 카드색 펠트 원을 둔다(대비 (b), ΔE 최소 27.4). 모두 iOS 26.5·27.0 시뮬레이터 실행 값이고, 글자 크기·동작 줄이기와의 표시는 Example 수동 확인이다.
- 툴바·밀어서 삭제 버튼에 컬러 이미지를 넣으면 시스템이 단색(템플릿)으로 칠하는지. 칠하면 원래 색으로 그리게(`renderingMode(.original)`) 할 수 있는지, 밀어서 삭제는 시스템이 그리는 영역이라 단색이 남는지.
  - 결과 (PR①): 툴바·밀어서 삭제 모두 미리 그린 원래 색 이미지(`AppImage.renderedImage(side:)`)가 컬러로 보이고 단색으로 칠해지지 않는다 (iOS 27.0 시뮬레이터, 라이트·다크).
- 사진 선택 버튼(`PhotoPickerButtonConfiguration.systemImage`, Client Photo)은 SF Symbol 이름을 받으므로 이미지를 넘기는 방식으로 바꿔야 한다.
  - 결과 (PR①): `image: ImageResource` 로 바꿨다 (Feature 가 `AppImage.photoAdd.resource` 를 넘긴다).
- 폴더 아이콘이 컬러가 되면 `FolderIconImage`·`FolderMenuLabel` 의 템플릿 칠하기를 빼고, 시스템 메뉴 Picker 안에서도 컬러로 보이는지 본다.
  - 결과 (PR①): 템플릿 칠하기를 뺐다 (에셋 `original`, 메뉴는 미리 그린 원래 색 이미지). 메뉴 Picker 접힌 행·펼친 메뉴(기본 글자 크기) 모두 컬러로 보이고, 큰 글자에서는 전처럼 펼친 메뉴의 아이콘을 시스템이 숨긴다 (iOS 27.0 시뮬레이터).
- 앱 아이콘: 홈 화면(60pt)·설정(29pt)·알림(20pt) 크기에서 형태가 보이는지, tinted 모드에서 iOS 가 다시 칠한 모양이 뭉개지지 않는지.
  - 결과 (PR①): 시뮬레이터 홈 화면(라이트)에서 형태가 보이고, 세 벌을 180·87·60·58·40px 로 줄여도 알아볼 수 있다. 시뮬레이터 홈 화면은 다크 모드에서도 아이콘 스타일이 라이트로 남고 아이콘 스타일(tinted)을 바꿀 수 없어, 다크·tinted 표시는 실기기에서 본다.
- 묶음 4 (폴더 확장): 27장 모두 이름·크기(아이콘 1024², 배경 1536×1024)·알파 없음이 맞았다. 아이콘은 PR① 과 같은 준비(Vision 마스크 ∪ 채도 키, 가장자리 회색 섞임 제거, 그림자 지움 → 알파 테두리 기준 여백 4% 정사각형 → 216×216), 배경은 1200×800 JPEG(품질 85) 이다. 커피 김·친구 볼터치 같은 작은 부분도 남았다. 폴더 폼은 20색을 고정 5열 격자(4줄), 24아이콘을 너비에 맞춘 6열 격자(4줄)로 그리며 라이트·다크에서 깨지지 않는다 (iOS 27 시뮬레이터 FolderManager Example).
- 묶음 5 (달력): 6장 모두 이름·크기(1024²)·알파 없음이 맞았다. 아이콘·일러스트 5장은 묶음 4 와 같은 준비(Vision 마스크 ∪ 채도 키, 가장자리 회색 섞임 제거, 그림자 지움 → 알파 테두리 기준 여백 4% 정사각형 → 216×216, `CalendarEmptyDay` 만 336×336)이고 라이트·다크 배경 위에서 가장자리가 깔끔했다. 종이는 원본이 이미 무채색(채널 차 0)이라 밝기(luma)만 평균 0.97 로 맞춘 1024×1024 JPEG(품질 85)이다(원본 평균 0.914, ×1.061). `IconChevronLeft` 는 뒤집은 자리 표시본 대신 받은 그림을 쓴다(빛이 왼쪽 위에서 온다).
- 묶음 6 (달력 후속): 3장 모두 이름·크기(1024²)·알파 없음이 맞았다. 묶음 5 와 같은 준비(Vision 마스크 ∪ 채도 키, 가장자리 회색 섞임 제거, 그림자 지움 → 알파 테두리 기준 여백 4% 정사각형 → 216×216)이고 라이트·다크 배경 위에서 가장자리가 깔끔했다. `IconChevronDown` 은 돌린 자리 표시본 대신 받은 그림을 쓴다(빛이 왼쪽 위에서 온다). 툴바의 달(음력)·달력(오늘) 그림이 뜻을 전하는지는 사용자가 실기기에서 보고 정한다.
- 묶음 7 (공유): 1장 이름·크기(1024²)·알파 없음이 맞았다. 묶음 6 과 같은 준비(Vision 마스크 ∪ 채도 키, 가장자리 회색 섞임 제거, 그림자 지움 → 알파 테두리 기준 여백 4% 정사각형 → 216×216)이고 라이트·다크 배경에서 가장자리가 깔끔했다(60·28pt 확인).
