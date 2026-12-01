# 디자인 에셋 (ChatGPT 이미지)

프로젝트 소유 문서다. 앱 화면의 그림(SF Symbol·코드로 그린 도형·자리 표시 에셋)을 사용자가 ChatGPT 로 만든 이미지로 바꾸기 위한 목록과 프롬프트다. 이미지를 받으면 이 목록대로 에셋을 넣고 코드를 바꾼다. 바꾼 뒤의 규칙(에셋 이름을 정하는 곳, 크기, 다크 모드)은 PRODUCT §2 "디자인 에셋" 행에 쓴다.

## 1. 범위
| 묶음 | 내용 | 바꾸는 방법 |
|---|---|---|
| A. 자리 표시 에셋 | 앱 아이콘, 폴더 아이콘 12개 + 미분류, 카드 기본 배경 6개, 일러스트 4개 | 같은 이름 그대로 그림만 바꾼다 (폴더 아이콘은 템플릿 → 컬러로 바뀌어 그리는 코드도 바꾼다) |
| B. 화면 아이콘 | 화면에 직접 쓰는 SF Symbol (툴바·약속 줄·빈 화면·오류·사진·체크·삭제·행 화살표) | 새 에셋 이름을 만들고 `Image(systemName:)` 을 에셋으로 바꾼다 |
| C. 도형 | 칩 캡슐, 강조 버튼 캡슐, 폴더 색 원, 아이콘 칸 원, 장 표시 점 | 흰 스티커 모양 두 개(캡슐·원)를 받아, 색별·다크용은 구현 때 팔레트 값(PRODUCT §2 "디자인 팔레트")으로 칠해 만든다. 캡슐은 가로로 늘려 쓴다 (양 끝을 고정하는 늘이기 영역) |

바꾸지 않는 것:
- 시스템이 그리는 것: 내비게이션 뒤로 가기 화살표, 메뉴, 알림창·확인 대화상자, 날짜 선택기, 권한 프롬프트. 앱이 바꿀 수 없다.
- 카드·상세 사진의 둥근 모서리 자르기와 카드 아래쪽 어두운 그라데이션. 그림이 아니라 사진을 자르는 틀과 흰 글자를 읽게 하는 장치다.

## 2. 만드는 방법
§3 의 묶음 프롬프트 세 개를 **그대로 복사해** ChatGPT 에 붙여 넣는다. 고칠 곳은 없다.
1. 새 대화에서 묶음 1 을 붙여 넣는다. 묶음 2·3 은 **같은 대화에서 이어서** 붙여 넣는다 (앞 묶음의 그림을 기준으로 스타일을 맞춘다).
2. 묶음마다 다 만들면 ChatGPT 가 파일 이름을 붙인 ZIP(`dday-assets-1.zip` 등)을 준다. ZIP 을 만들지 못하면 그림마다 파일 이름을 캡션으로 달아 주므로 그 이름으로 저장한다.
3. 중간에 멈추면 `continue` 라고 보낸다 (프롬프트가 멈춘 곳 다음 파일 이름을 알려 달라고 시킨다).
4. 세 묶음의 파일을 한 폴더에 모아 경로를 알려 준다. 앱에 넣을 크기(@2x·@3x)로 줄이기·알파 확인은 구현 때 한다.

한 번에 만들 수 있는 장수, ChatGPT 의 Python 이 만든 이미지를 읽어 ZIP 으로 묶을 수 있는지는 직접 확인하지 못했다. 그래서 프롬프트에 캡션으로 대신하는 방법을 함께 넣었다.

## 3. 붙여 넣을 프롬프트

### 묶음 1 — 앱 아이콘·일러스트·카드 배경 (13장)
```
You are making image assets for an iOS app called "D-day", a cute pastel D-day counter for women in their teens and twenties. Generate the images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE (keep it identical across the whole set):
Cute Korean "dakku" (diary decorating) sticker style. Soft rounded shapes, gentle flat shading with a small highlight, thin dark plum outline (#4A3F4B), and a thick white sticker border around each object. No text, no letters, no numbers, no watermark. Use only this palette: blush pink #FF8FB1, lavender #C9B6FF, peach #FFC6A8, mint #A8E6CF, butter #FFE8A3, cream #FFF8F6, white #FFFFFF, plum #4A3F4B. Centered, with even empty margin.

BACKGROUND RULES:
- "transparent" = PNG with a real alpha channel, nothing behind the object.
- "opaque" = full-bleed background, no transparency at all.

ITEMS (filename | size | background | content):
1. AppIcon.png | 1024x1024 | opaque | iOS app icon, full-bleed square, no rounded corners (iOS rounds them). A cute pastel calendar page sticker with a small heart and a sparkle on a soft cream-to-blush-pink background.
2. AppIcon-Dark.png | 1024x1024 | opaque | The same icon design as item 1, dark mode version: same calendar sticker on a deep plum background (#1E1A22), slightly softer colors.
3. AppIcon-Tinted.png | 1024x1024 | opaque | The same icon design as item 1, monochrome grayscale version: light gray shapes on a black background, high contrast, no color.
4. OnboardingDDays.png | 1024x1024 | transparent | Illustration: two overlapping D-day cards like stickers, one with a tiny photo of a flower and a heart, a small calendar page beside them.
5. OnboardingFolders.png | 1024x1024 | transparent | Illustration: three cute pastel folders (pink, mint, lavender) peeking out with tiny icons (cake, house, heart), and a small padlock with a heart to suggest privacy.
6. OnboardingNotifications.png | 1024x1024 | transparent | Illustration: a cute butter-yellow bell with tiny sparkles and a small calendar page, cheerful mood.
7. HomeEmptyIllustration.png | 1024x1024 | transparent | Illustration: an empty calendar page with a big plus sticker and a tiny sparkle, inviting the user to add something.
8. FolderBackgroundBlushPink.png | 1536x1024 | opaque | Wide background pattern, no sticker border: soft blush pink (#FF8FB1 mixed with white) paper texture with tiny scattered hearts and dots. Keep the bottom third calm and less busy (white text will sit there).
9. FolderBackgroundLavender.png | 1536x1024 | opaque | Same style as item 8, soft lavender (#C9B6FF mixed with white) with tiny stars and dots.
10. FolderBackgroundPeach.png | 1536x1024 | opaque | Same style as item 8, soft peach (#FFC6A8 mixed with white) with tiny cakes and confetti.
11. FolderBackgroundMint.png | 1536x1024 | opaque | Same style as item 8, soft mint (#A8E6CF mixed with white) with tiny leaves and dots.
12. FolderBackgroundButter.png | 1536x1024 | opaque | Same style as item 8, soft butter yellow (#FFE8A3 mixed with white) with tiny sparkles and dots.
13. DefaultCardBackground.png | 1536x1024 | opaque | Same style as item 8, a gentle blush pink to lavender diagonal blend with tiny hearts and stars.

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. AppIcon.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as PNG (keep alpha for "transparent" items; convert "opaque" items to RGB with no alpha channel), put them in one ZIP named dday-assets-1.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

### 묶음 2 — 폴더 아이콘 (13장)
```
Continue making image assets for the same "D-day" app. Use exactly the same sticker style as the previous images in this chat. Generate the images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE:
Cute Korean "dakku" (diary decorating) sticker style. Soft rounded shapes, gentle flat shading with a small highlight, thin dark plum outline (#4A3F4B), and a thick white sticker border around the object. No text, no letters, no numbers, no watermark. Use only this palette: blush pink #FF8FB1, lavender #C9B6FF, peach #FFC6A8, mint #A8E6CF, butter #FFE8A3, cream #FFF8F6, white #FFFFFF, plum #4A3F4B. One single object, centered, filling about 80% of the canvas, simple and bold so it is still readable at a very small size (14 points).

ALL ITEMS: 1024x1024, transparent background (PNG with a real alpha channel, nothing behind the object).

ITEMS (filename | content):
1. FolderIconCake.png | a small birthday cake with one candle
2. FolderIconHouse.png | a cozy little house with a heart window
3. FolderIconHeart.png | a puffy heart
4. FolderIconStar.png | a chubby star
5. FolderIconGift.png | a wrapped gift box with a ribbon bow
6. FolderIconAirplane.png | a small airplane
7. FolderIconBook.png | a closed book
8. FolderIconBriefcase.png | a small briefcase
9. FolderIconGraduationCap.png | a graduation cap with a tassel
10. FolderIconMusicNote.png | a music note
11. FolderIconPawprint.png | a pet paw print
12. FolderIconSparkles.png | sparkles (one big four-point star and two small ones)
13. FolderIconUnfiled.png | an empty little storage tray

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. FolderIconCake.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as PNG with alpha, put them in one ZIP named dday-assets-2.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

### 묶음 3 — 화면 아이콘·도형 (15장)
```
Continue making image assets for the same "D-day" app. Use exactly the same sticker style as the previous images in this chat. Generate the images listed below, ONE IMAGE PER ITEM, in this exact order. Do not combine several items into one image.

STYLE FOR EVERY IMAGE:
Cute Korean "dakku" (diary decorating) sticker style. Soft rounded shapes, gentle flat shading with a small highlight, thin dark plum outline (#4A3F4B), and a thick white sticker border around the object. No text, no letters, no numbers, no watermark. Use only this palette: blush pink #FF8FB1, lavender #C9B6FF, peach #FFC6A8, mint #A8E6CF, butter #FFE8A3, cream #FFF8F6, white #FFFFFF, plum #4A3F4B. One single object, centered, filling about 80% of the canvas, simple and bold so it is still readable at a small size (about 20 points).

ALL ITEMS: 1024x1024, transparent background (PNG with a real alpha channel, nothing behind the object).

ITEMS (filename | content):
1. IconInfo.png | a small round information badge with an "i" drawn as a simple shape (a dot and a short bar), not as a font letter
2. IconFolderManage.png | a pastel folder
3. IconAdd.png | a chunky plus sign
4. IconHeart.png | a small heart, slightly different pose from a plain puffy heart
5. IconPhone.png | a small smartphone with a tiny heart on the screen
6. IconLock.png | a small padlock with a heart-shaped keyhole
7. IconLoadError.png | a small sad cloud with a tiny raindrop
8. IconFilterEmpty.png | a small empty box, slightly open
9. IconPhotoPlaceholder.png | a small photo frame with a mountain and a sun
10. IconPhotoAdd.png | a small stack of two photos with a tiny plus
11. IconCheck.png | a chunky check mark
12. IconTrash.png | a small trash can
13. IconChevron.png | a small rounded right-pointing arrow
14. StickerCapsule.png | a plain horizontal capsule (pill) shape, pure white fill, thin plum outline and white sticker border, no icon and no decoration, width about 3 times the height
15. StickerCircle.png | a plain circle, pure white fill, thin plum outline and white sticker border, no icon and no decoration

HOW TO DELIVER:
- Under each image, write its exact filename as the caption (for example "1. IconInfo.png").
- If you cannot finish all items in one reply, stop after the last finished item and tell me the next item number and filename. When I say "continue", go on from there.
- When all items are done, use Python to save every generated image with its exact filename as PNG with alpha, put them in one ZIP named dday-assets-3.zip, and give me the download link. If Python cannot access the generated images, say so and I will save them by the captions.
```

## 4. 목록 (파일 이름 → 쓰는 곳)
프롬프트(§3)에 있는 그림이 앱의 어디에 쓰이는지다. 구현 때 이 표로 에셋을 넣는다.

### A1. 앱 아이콘 (묶음 1, 1024×1024, 불투명·알파 없음)
| 파일 이름 | 쓰는 곳 |
|---|---|
| `AppIcon` | App `Resources/Assets.xcassets/AppIcon` 라이트 |
| `AppIcon-Dark` | 같은 곳 다크 |
| `AppIcon-Tinted` | 같은 곳 tinted |

### A2. 폴더 아이콘 (묶음 2, 1024×1024, 투명)
지금은 글자색으로 칠하는 단색 템플릿이다. 컬러 스티커로 바꾸면 폴더 색 원·칩 위에 그대로 올라간다.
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
| `FolderIconUnfiled` | 미분류 (지금 SF Symbol `tray`) |

### A3. 카드 기본 배경 (묶음 1, 1536×1024 가로, 불투명)
사진이 없는 카드·상세의 배경이다. 카드 아래쪽에 흰 글자(제목·D-day)가 올라가므로 아래 1/3 은 무늬를 옅게 했다.
| 파일 이름 | 쓰는 곳 |
|---|---|
| `FolderBackgroundBlushPink`·`Lavender`·`Peach`·`Mint`·`Butter` | 그 색 폴더의 사진 없는 카드·상세 |
| `DefaultCardBackground` | 미분류의 사진 없는 카드·상세 |

### A4. 일러스트 (묶음 1, 1024×1024, 투명)
| 파일 이름 | 쓰는 곳 |
|---|---|
| `OnboardingDDays` | 첫 실행 안내 ①장 (280pt) |
| `OnboardingFolders` | 첫 실행 안내 ②장 (280pt) |
| `OnboardingNotifications` | 첫 실행 안내 ③장 (280pt) |
| `HomeEmptyIllustration` | 홈 빈 화면 (160pt) |

### B. 화면 아이콘 (묶음 3, 1024×1024, 투명)
| 파일 이름 | 지금 (SF Symbol) | 쓰는 곳 |
|---|---|---|
| `IconInfo` | `info.circle` | 홈 툴바 [앱 정보] |
| `IconFolderManage` | `folder` | 홈 툴바 [폴더 관리] |
| `IconAdd` | `plus` | 홈 툴바 [추가], 폴더 관리 [새 폴더] |
| `IconHeart` | `heart`·`heart.fill` | 앱 정보·안내 약속 "무료·광고 없음" |
| `IconPhone` | `iphone` | 앱 정보 약속 "기기 안에만" |
| `IconLock` | `lock`·`lock.fill` | 앱 정보·안내 약속 "서버·로그인 없음" |
| `IconLoadError` | `exclamationmark.triangle` | 홈 불러오기 오류 |
| `IconFilterEmpty` | `tray` | 홈 필터 결과 없음 |
| `IconPhotoPlaceholder` | `photo` | 편집 화면 사진 자리 |
| `IconPhotoAdd` | `photo.on.rectangle` | 편집 화면 [사진 추가]·[사진 바꾸기] |
| `IconCheck` | `checkmark` | 폴더 폼 색 고르기 선택 표시 |
| `IconTrash` | `trash` | 홈·폴더 관리 밀어서 삭제 |
| `IconChevron` | `chevron.right` | 폴더 관리 목록 행 화살표 |

### C. 도형 (묶음 3, 1024×1024, 투명)
흰 모양 하나씩만 받는다. 색별(폴더 색 5·강조색·옅은 채우기)·다크용은 구현 때 이 모양의 안쪽을 팔레트 값으로 칠해 만들고, 캡슐은 양 끝을 고정하고 가운데를 늘려 칩·버튼 길이에 맞춘다.
| 파일 이름 | 쓰는 곳 |
|---|---|
| `StickerCapsule` | 홈 필터 칩, 강조 버튼(다음·알림 받기·디데이 추가·다시 시도) |
| `StickerCircle` | 폴더 색 원(26pt·40pt), 아이콘 고르기 칸(44pt), 장 표시 점(8pt) |

## 5. 구현 때 확인할 것 (이미지를 받은 뒤)
문서만 보고 정하지 않고 시뮬레이터에서 실행해 본 값으로 정한다.
- 받은 파일: 41장이 모두 있는지, 투명이어야 할 것에 알파가 있는지, 앱 아이콘에 알파가 없는지(있으면 없애고 넣는다, PRODUCT §2 "디자인 에셋"). 앱 아이콘이 이미 둥근 모서리로 그려졌으면 다시 받는다.
- 툴바·밀어서 삭제 버튼에 컬러 이미지를 넣으면 시스템이 단색(템플릿)으로 칠하는지. 칠하면 원래 색으로 그리게(`renderingMode(.original)`) 할 수 있는지, 밀어서 삭제는 시스템이 그리는 영역이라 단색이 남는지.
- 사진 선택 버튼(`PhotoPickerButtonConfiguration.systemImage`, Client Photo)은 SF Symbol 이름을 받으므로 이미지를 넘기는 방식으로 바꿔야 한다.
- 폴더 아이콘이 컬러가 되면 `FolderIconImage`·`FolderMenuLabel` 의 템플릿 칠하기를 빼고, 시스템 메뉴 Picker 안에서도 컬러로 보이는지 본다.
- 캡슐 늘이기(양 끝 고정 영역)가 글자 크기 설정(Dynamic Type)·동작 줄이기(`appSelectionScale`·`.appPressable`)와 함께 깨지지 않는지.
- 가장 작은 크기(칩 아이콘 14pt, 장 표시 점 8pt)에서 알아볼 수 있는지. 안 되면 그 크기용 그림을 따로 받는다.
