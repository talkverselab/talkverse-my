import 'package:flutter/material.dart';

import '../core/embed_env.dart';
import '../core/l10n.dart';
import '../core/theme.dart';

/// 동네 지도의 장소 하나. 자리(ix·iy, 0~1)는 모든 나라 지도가 같다 — ko `assets/data/map_places.json` 그대로(12-13 L0_MAP_GUIDE).
/// 장소를 새로 만들거나 자리를 옮기지 않는다(그림의 건물과 어긋난다). 이름만 이 나라 생활에 맞춘다.
class L0Place {
  final String id, emoji;
  final double x, y;
  const L0Place(this.id, this.emoji, this.x, this.y);

  /// 화면 언어 이름 — 문구 뽑기 도구가 잡게 tr 글자 그대로.
  String get name => switch (id) {
        'home' => tr('우리 집'),
        'store' => tr('가게'),
        'cafe' => tr('찻집'), // 미얀마는 찻집(လက်ဖက်ရည်ဆိုင်)이 동네 사랑방
        'office' => tr('회사'),
        'school' => tr('학교'),
        'subway' => tr('역'), // 양곤엔 지하철이 없다 — 그림의 계단은 그냥 「역」
        'restaurant' => tr('식당'),
        'hospital' => tr('병원'),
        'park' => tr('공원'),
        'bus' => tr('버스 정류장'),
        _ => id,
      };

  static const all = [
    L0Place('home', '🏠', 0.213, 0.175),
    L0Place('store', '🏪', 0.428, 0.175),
    L0Place('cafe', '🍵', 0.63, 0.2),
    L0Place('office', '🏢', 0.819, 0.15),
    L0Place('school', '🏫', 0.199, 0.392),
    L0Place('subway', '🚉', 0.43, 0.475),
    L0Place('restaurant', '🍜', 0.658, 0.467),
    L0Place('hospital', '🏥', 0.847, 0.534),
    L0Place('park', '🌳', 0.169, 0.734),
    L0Place('bus', '🚏', 0.574, 0.692),
  ];
}

/// L0 상황 지도 — 그림 지도(assets/images/map/l0_town.jpg = 서버 art/map/my/l0_town.jpg) 위에 장소 핀(본보기 ko `features/l0/l0_map.dart`).
/// 핀 위 숫자 = 끝낸 묶음 / 묶음 수. 핀은 44 이상, 이름표는 칸보다 길면 줄여서 보인다(외부 리뷰 — ko 이름표가 잘렸던 것).
class L0PlaceMap extends StatelessWidget {
  final List<L0Place> places;
  final Map<String, int> done, total;
  final void Function(L0Place) onTap;
  const L0PlaceMap({super.key, required this.places, required this.done, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 3 / 2,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: const Color(0xFFDCEBF5), borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line)),
          child: LayoutBuilder(builder: (context, c) {
            final pin = (c.maxWidth / 10).clamp(44.0, 58.0);
            final label = c.maxWidth * 0.2;
            final h = pin + 22;
            return Stack(children: [
              Positioned.fill(child: Image.asset(assetPath('assets/images/map/l0_town.jpg'), fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink())),
              for (final p in places)
                Positioned(
                  left: (p.x * c.maxWidth - label / 2).clamp(0.0, c.maxWidth - label),
                  top: (p.y * c.maxHeight - pin * 0.9).clamp(0.0, c.maxHeight - h),
                  width: label,
                  child: _Pin(place: p, size: pin, done: done[p.id] ?? 0, total: total[p.id] ?? 0, onTap: () => onTap(p)),
                ),
            ]);
          }),
        ),
      );
}

class _Pin extends StatelessWidget {
  final L0Place place;
  final double size;
  final int done, total;
  final VoidCallback onTap;
  const _Pin({required this.place, required this.size, required this.done, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final all = total > 0 && done >= total;
    return Semantics(
      button: true,
      label: '${place.name} $done/$total',
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('l0-pin-${place.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: all ? AppColors.matcha : AppColors.sumi, width: 2),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 6, offset: const Offset(0, 2))],
              ),
              child: Text(place.emoji, style: TextStyle(fontSize: size * 0.46)),
            ),
            if (total > 0)
              Positioned(
                right: -8,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: done > 0 ? AppColors.matcha : AppColors.muted, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)),
                  child: Text('$done/$total', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
              ),
          ]),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(8)),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(place.name, maxLines: 1, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.sumi))),
          ),
        ]),
      ),
    );
  }
}
