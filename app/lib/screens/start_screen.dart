import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 켤 때 준비(자료 넣기·서버 확인)를 하는 동안 바로 보이는 첫 화면(2026-12-25). 로고에 멈춘 것처럼 보이지 않게 아무 준비 없이 그려진다.
/// 화면 언어를 아직 모를 수 있어 글자는 언어 이름(미얀마어)만.
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});
  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: AppColors.cal,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('မြန်မာ',
                  locale: Locale('my', 'MM'),
                  style: TextStyle(fontSize: 40, height: 1.8, fontWeight: FontWeight.w800, color: AppColors.tinta, decoration: TextDecoration.none, fontFamilyFallback: ['NotoSansMyanmar'])),
              SizedBox(height: 16),
              SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.rojo)),
            ]),
          ),
        ),
      );
}
