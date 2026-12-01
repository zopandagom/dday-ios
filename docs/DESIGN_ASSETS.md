# 디자인 에셋 (ChatGPT 이미지)

프로젝트 소유 문서다. 앱 화면의 그림(SF Symbol·코드로 그린 도형·자리 표시 에셋)을 사용자가 ChatGPT 로 만든 이미지로 바꾸기 위한 목록과 프롬프트다. 이미지를 받으면 이 목록대로 에셋을 넣고 코드를 바꾼다. 바꾼 뒤의 규칙(에셋 이름을 정하는 곳, 크기, 다크 모드)은 PRODUCT §2 "디자인 에셋" 행에 쓴다.

## 1. 범위
| 묶음 | 내용 | 바꾸는 방법 |
|---|---|---|
| A. 자리 표시 에셋 | 앱 아이콘, 폴더 아이콘 12개, 카드 기본 배경 6개, 일러스트 4개 | 같은 이름 그대로 그림만 바꾼다 (폴더 아이콘은 템플릿 → 컬러로 바뀌어 그리는 코드도 바꾼다) |
| B. 화면 아이콘 | 화면에 직접 쓰는 SF Symbol (툴바·약속 줄·빈 화면·오류·미분류·사진·체크·삭제·행 화살표) | 새 에셋 이름을 만들고 `Image(systemName:)` 을 에셋으로 바꾼다 |
| C. 도형 | 칩 캡슐, 강조 버튼 캡슐, 폴더 색 원, 아이콘 칸 원, 장 표시 점 | 흰 스티커 모양 두 개(캡슐·원)를 받아, 색별·다크용은 구현 때 팔레트 값(PRODUCT §2 "디자인 팔레트")으로 칠해 만든다. 캡슐은 가로로 늘려 쓴다 (양 끝을 고정하는 늘이기 영역) |

바꾸지 않는 것:
- 시스템이 그리는 것: 내비게이션 뒤로 가기 화살표, 메뉴, 알림창·확인 대화상자, 날짜 선택기, 권한 프롬프트. 앱이 바꿀 수 없다.
- 카드·상세 사진의 둥근 모서리 자르기와 카드 아래쪽 어두운 그라데이션. 그림이 아니라 사진을 자르는 틀과 흰 글자를 읽게 하는 장치다.

## 2. 공통 스타일
모든 그림을 같은 세트로 보이게 하려고, 요청마다 아래 공통 스타일 문단을 프롬프트 앞에 붙인다.

```
Cute Korean "dakku" (diary decorating) sticker style for a pastel D-day app aimed at women in their teens and twenties.
Soft rounded shapes, gentle flat shading with a small highlight, thin dark plum outline (#4A3F4B),
and a thick white sticker border around the whole shape. No text, no letters, no numbers, no watermark.
Palette only: blush pink #FF8FB1, lavender #C9B6FF, peach #FFC6A8, mint #A8E6CF, butter #FFE8A3,
cream #FFF8F6, white #FFFFFF, plum #4A3F4B. Centered, with even empty margin around it.
```

- 투명 배경이 필요한 그림은 끝에 `Transparent background (PNG with alpha).` 를 붙인다. 불투명 그림(앱 아이콘·카드 배경)은 붙이지 않는다.
- 한 번에 한 장씩 만든다. 같은 대화에서 이어 만들고, 마음에 드는 첫 아이콘을 다시 올려 "같은 스타일로" 라고 하면 세트가 맞는다.
- 글자는 넣지 않는다 (한국어·영어 화면에 같은 그림을 쓴다).
- 크기는 ChatGPT 가 만드는 크기(1024×1024, 가로 1536×1024)로 받는다. 앱에 넣을 크기(@2x·@3x)로 줄이는 것은 구현 때 한다.

## 3. 받는 방법
- 파일 이름 = 아래 표의 "파일 이름" (확장자 `.png`). 한 폴더에 모아 경로를 알려 준다.
- 투명 배경 그림은 알파 채널이 있는 PNG 여야 한다. 앱 아이콘은 알파가 없어야 한다 (넣을 때 알파를 없애고 확인한다, PRODUCT §2 "디자인 에셋").
- 받은 뒤 구현 때 확인하는 것: 크기를 줄였을 때(가장 작은 칩 아이콘 14pt) 알아볼 수 있는지, 라이트·다크 배경 모두에서 테두리가 보이는지.

## 4. 목록

### A1. 앱 아이콘 (3장, 1024×1024, 불투명·알파 없음)
| 파일 이름 | 프롬프트 (공통 스타일 뒤에) |
|---|---|
| `AppIcon` | `iOS app icon, full-bleed square, no rounded corners (the system rounds them). A cute pastel calendar page sticker with a small heart and a sparkle, on a soft cream-to-blush-pink background. Opaque background, no transparency.` |
| `AppIcon-Dark` | `Same icon design as before, dark mode version: same calendar sticker on a deep plum background (#1E1A22), slightly softer colors. Opaque background, no transparency.` |
| `AppIcon-Tinted` | `Same icon design as before, monochrome grayscale version: light gray shapes on a black background, high contrast, no color. Opaque background, no transparency.` |

### A2. 폴더 아이콘 (13장, 1024×1024, 투명)
지금은 글자색으로 칠하는 단색 템플릿이다. 컬러 스티커로 바꾸면 폴더 색 원·칩 위에 그대로 올라간다.
| 파일 이름 | 그림 | 프롬프트 (공통 스타일 뒤에, 끝에 투명 배경 문장) |
|---|---|---|
| `FolderIconCake` | 케이크 (생일) | `A single small birthday cake sticker icon with one candle.` |
| `FolderIconHouse` | 집 (가족) | `A single cozy little house sticker icon with a heart window.` |
| `FolderIconHeart` | 하트 (연인) | `A single puffy heart sticker icon.` |
| `FolderIconStar` | 별 (기타) | `A single chubby star sticker icon.` |
| `FolderIconGift` | 선물 | `A single wrapped gift box sticker icon with a ribbon bow.` |
| `FolderIconAirplane` | 비행기 | `A single small airplane sticker icon.` |
| `FolderIconBook` | 책 | `A single closed book sticker icon.` |
| `FolderIconBriefcase` | 서류가방 | `A single small briefcase sticker icon.` |
| `FolderIconGraduationCap` | 학사모 | `A single graduation cap sticker icon with a tassel.` |
| `FolderIconMusicNote` | 음표 | `A single music note sticker icon.` |
| `FolderIconPawprint` | 발자국 | `A single pet paw print sticker icon.` |
| `FolderIconSparkles` | 반짝이 | `A single sparkles sticker icon (one big four-point star and two small ones).` |
| `FolderIconUnfiled` | 미분류 (지금 `tray`) | `A single empty little storage tray sticker icon.` |

### A3. 카드 기본 배경 (6장, 1536×1024 가로, 불투명)
사진이 없는 카드·상세의 배경이다. 카드 아래쪽에 흰 글자(제목·D-day)가 올라가므로 아래 1/3 은 무늬를 옅게 한다.
| 파일 이름 | 프롬프트 (공통 스타일 뒤에) |
|---|---|
| `FolderBackgroundBlushPink` | `Wide 3:2 background pattern: soft blush pink (#FF8FB1 mixed with white) paper texture with tiny scattered hearts and dots. Keep the bottom third calm and less busy. Opaque, no border, no sticker outline.` |
| `FolderBackgroundLavender` | `Same style background, soft lavender (#C9B6FF mixed with white) with tiny stars and dots.` |
| `FolderBackgroundPeach` | `Same style background, soft peach (#FFC6A8 mixed with white) with tiny cakes and confetti.` |
| `FolderBackgroundMint` | `Same style background, soft mint (#A8E6CF mixed with white) with tiny leaves and dots.` |
| `FolderBackgroundButter` | `Same style background, soft butter yellow (#FFE8A3 mixed with white) with tiny sparkles and dots.` |
| `DefaultCardBackground` | `Same style background, a gentle blush pink to lavender diagonal blend with tiny hearts and stars.` |

### A4. 일러스트 (4장, 1024×1024, 투명)
| 파일 이름 | 쓰는 곳 | 프롬프트 (공통 스타일 뒤에, 끝에 투명 배경 문장) |
|---|---|---|
| `OnboardingDDays` | 첫 실행 안내 ①장 (280pt) | `Illustration: two overlapping D-day cards like stickers, one with a tiny photo of a flower and a heart, a small calendar page beside them.` |
| `OnboardingFolders` | 첫 실행 안내 ②장 (280pt) | `Illustration: three cute pastel folders (pink, mint, lavender) peeking out with tiny icons (cake, house, heart), and a small padlock with a heart to suggest privacy.` |
| `OnboardingNotifications` | 첫 실행 안내 ③장 (280pt) | `Illustration: a cute butter-yellow bell with tiny sparkles and a small calendar page, cheerful mood.` |
| `HomeEmptyIllustration` | 홈 빈 화면 (160pt) | `Illustration: an empty calendar page with a big plus sticker and a tiny sparkle, inviting the user to add something.` |

### B. 화면 아이콘 (13장, 1024×1024, 투명)
| 파일 이름 | 지금 (SF Symbol) | 쓰는 곳 | 프롬프트 (공통 스타일 뒤에, 끝에 투명 배경 문장) |
|---|---|---|---|
| `IconInfo` | `info.circle` | 홈 툴바 [앱 정보] | `A single small round "i" information badge sticker icon (draw the i as a simple shape, not text).` |
| `IconFolderManage` | `folder` | 홈 툴바 [폴더 관리] | `A single pastel folder sticker icon.` |
| `IconAdd` | `plus` | 홈 툴바 [추가], 폴더 관리 [새 폴더] | `A single chunky plus sign sticker icon.` |
| `IconHeart` | `heart`·`heart.fill` | 앱 정보·안내 약속 "무료·광고 없음" | `A single small heart sticker icon, slightly different pose from the folder heart.` |
| `IconPhone` | `iphone` | 앱 정보 약속 "기기 안에만" | `A single small smartphone sticker icon with a tiny heart on the screen.` |
| `IconLock` | `lock`·`lock.fill` | 앱 정보·안내 약속 "서버·로그인 없음" | `A single small padlock sticker icon with a heart keyhole.` |
| `IconLoadError` | `exclamationmark.triangle` | 홈 불러오기 오류 | `A single small sad cloud sticker icon with a tiny raindrop.` |
| `IconFilterEmpty` | `tray` | 홈 필터 결과 없음 | `A single small empty box sticker icon, slightly open.` |
| `IconPhotoPlaceholder` | `photo` | 편집 화면 사진 자리 | `A single small photo frame sticker icon with a mountain and sun.` |
| `IconPhotoAdd` | `photo.on.rectangle` | 편집 화면 [사진 추가]·[사진 바꾸기] | `A single small stack of two photos sticker icon with a tiny plus.` |
| `IconCheck` | `checkmark` | 폴더 폼 색 고르기 선택 표시 | `A single chunky check mark sticker icon.` |
| `IconTrash` | `trash` | 홈·폴더 관리 밀어서 삭제 | `A single small trash can sticker icon.` |
| `IconChevron` | `chevron.right` | 폴더 관리 목록 행 화살표 | `A single small rounded right-pointing arrow sticker icon.` |

### C. 도형 (2장, 1024×1024, 투명)
흰 모양 하나씩만 만든다. 색별(폴더 색 5·강조색·옅은 채우기)·다크용은 구현 때 이 모양의 안쪽을 팔레트 값으로 칠해 만들고, 캡슐은 양 끝을 고정하고 가운데를 늘려 칩·버튼 길이에 맞춘다.
| 파일 이름 | 쓰는 곳 | 프롬프트 (공통 스타일 뒤에, 끝에 투명 배경 문장) |
|---|---|---|
| `StickerCapsule` | 홈 필터 칩, 강조 버튼(다음·알림 받기·디데이 추가·다시 시도) | `A plain horizontal capsule (pill) shape sticker, pure white fill, thin plum outline and white sticker border, no icon, no decoration, width about 3 times the height.` |
| `StickerCircle` | 폴더 색 원(26pt·40pt), 아이콘 고르기 칸(44pt), 장 표시 점(8pt) | `A plain circle sticker shape, pure white fill, thin plum outline and white sticker border, no icon, no decoration.` |

## 5. 구현 때 확인할 것 (이미지를 받은 뒤)
문서만 보고 정하지 않고 시뮬레이터에서 실행해 본 값으로 정한다.
- 툴바·밀어서 삭제 버튼에 컬러 이미지를 넣으면 시스템이 단색(템플릿)으로 칠하는지. 칠하면 원래 색으로 그리게(`renderingMode(.original)`) 할 수 있는지, 밀어서 삭제는 시스템이 그리는 영역이라 단색이 남는지.
- 사진 선택 버튼(`PhotoPickerButtonConfiguration.systemImage`, Client Photo)은 SF Symbol 이름을 받으므로 이미지를 넘기는 방식으로 바꿔야 한다.
- 폴더 아이콘이 컬러가 되면 `FolderIconImage`·`FolderMenuLabel` 의 템플릿 칠하기를 빼고, 시스템 메뉴 Picker 안에서도 컬러로 보이는지 본다.
- 캡슐 늘이기(양 끝 고정 영역)가 글자 크기 설정(Dynamic Type)·동작 줄이기(`appSelectionScale`·`.appPressable`)와 함께 깨지지 않는지.
- 가장 작은 크기(칩 아이콘 14pt, 장 표시 점 8pt)에서 알아볼 수 있는지. 안 되면 그 크기용 그림을 따로 받는다.
