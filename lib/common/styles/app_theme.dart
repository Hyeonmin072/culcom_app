import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 앱 전체 테마 설정 (Material 3 + GoogleFonts)
/// 화이트 기반 디자인 + 붉은 포인트 컬러
class AppTheme {
  // 포인트 컬러 (고양이 안경 색깔 - 붉은색)
  static const Color _pointColor = Color(0xFFE53935); // 붉은 포인트 컬러
  
  /// Material 3 테마 생성
  static ThemeData get lightTheme {
    // 화이트 기반 색상 팔레트 생성
    final colorScheme = ColorScheme.light(
      // Primary: 붉은 포인트 컬러
      primary: _pointColor,
      onPrimary: Colors.white,
      primaryContainer: _pointColor.withOpacity(0.1), // 매우 연한 붉은색
      onPrimaryContainer: _pointColor,
      
      // Secondary: 회색 계열
      secondary: Colors.grey[600]!,
      onSecondary: Colors.white,
      secondaryContainer: Colors.grey[100]!,
      onSecondaryContainer: Colors.grey[900]!,
      
      // Tertiary: 회색 계열
      tertiary: Colors.grey[500]!,
      onTertiary: Colors.white,
      tertiaryContainer: Colors.grey[50]!,
      onTertiaryContainer: Colors.grey[800]!,
      
      // 에러: 붉은색 계열
      error: Color(0xFFD32F2F),
      onError: Colors.white,
      errorContainer: Color(0xFFFFEBEE),
      onErrorContainer: Color(0xFFC62828),
      
      // 배경: 화이트 기반
      background: Colors.white,
      onBackground: Colors.black87,
      surface: Colors.white,
      onSurface: Colors.black87,
      
      // Surface variants: 매우 연한 회색
      surfaceVariant: Colors.grey[50]!,
      onSurfaceVariant: Colors.grey[700]!,
      
      // Outline: 연한 회색
      outline: Colors.grey[300]!,
      outlineVariant: Colors.grey[200]!,
      
      // Shadow: 투명
      shadow: Colors.black.withOpacity(0.1),
      scrim: Colors.black.withOpacity(0.5),
      inverseSurface: Colors.grey[900]!,
      onInverseSurface: Colors.white,
      inversePrimary: _pointColor.withOpacity(0.8),
    );
    
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.white, // 전체 배경을 흰색으로
      textTheme: GoogleFonts.notoSansKrTextTheme().apply(
        bodyColor: Colors.black87,
        displayColor: Colors.black87,
      ),
      // Material 3 컴포넌트 스타일 커스터마이징
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: Colors.black87),
        titleTextStyle: GoogleFonts.notoSansKr(
          color: Colors.black87,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardTheme(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: Colors.grey[200]!,
            width: 1,
          ),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        backgroundColor: Colors.white,
        selectedItemColor: _pointColor, // 선택된 아이템: 붉은색
        unselectedItemColor: Colors.grey[500]!,
        selectedLabelStyle: GoogleFonts.notoSansKr(fontSize: 12),
        unselectedLabelStyle: GoogleFonts.notoSansKr(fontSize: 12),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.grey[200]!,
        thickness: 1,
        space: 1,
      ),
      // 버튼 테마: 붉은 포인트 컬러 사용
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _pointColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _pointColor,
          side: BorderSide(color: _pointColor, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: _pointColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
      // FloatingActionButton 테마
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _pointColor,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      // Chip 테마
      chipTheme: ChipThemeData(
        backgroundColor: Colors.grey[100]!,
        selectedColor: _pointColor.withOpacity(0.2),
        labelStyle: GoogleFonts.notoSansKr(color: Colors.black87),
        secondaryLabelStyle: GoogleFonts.notoSansKr(color: _pointColor),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      // Input decoration 테마
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey[50]!,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: _pointColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
      ),
    );
  }
}

