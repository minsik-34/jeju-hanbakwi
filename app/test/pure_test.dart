// 순수 함수와 응답 모양 시험. 웹의 lib/spots.test.ts · lib/local.test.ts 와 같은 기대값을 씁니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:jeju_hanbakwi/config.dart';
import 'package:jeju_hanbakwi/local.dart';
import 'package:jeju_hanbakwi/models/chat.dart';
import 'package:jeju_hanbakwi/models/local.dart';
import 'package:jeju_hanbakwi/models/spot.dart';
import 'package:jeju_hanbakwi/spots.dart';

import 'support.dart';

void main() {
  group('상담 기록 도우미', () {
    test('canSaveChat: AI 답이 있고 기다리는 중이 아닐 때만', () {
      const q = ChatTurn(role: 'user', content: '질문');
      const a = ChatTurn(role: 'assistant', content: '답');
      expect(canSaveChat([], false), isFalse);
      expect(canSaveChat([q], false), isFalse);
      expect(canSaveChat([q, a], true), isFalse);
      expect(canSaveChat([q, a], false), isTrue);
    });

    test('formatSavedAt: UTC 를 한국 시간으로(날짜가 넘어가도)', () {
      expect(formatSavedAt('2026-12-04T04:40:17Z'), '12월 4일 13:40');
      expect(formatSavedAt('2026-12-04T15:05:00+00:00'), '12월 5일 00:05');
    });
  });

  group('findSpots', () {
    final spots = sampleSpots();

    test('조건이 없으면 전부 돌려준다', () {
      expect(findSpots(spots), hasLength(spots.length));
    });
    test('검색어는 이름이나 한 줄 소개에서 찾는다 (앞뒤 공백 무시)', () {
      expect(findSpots(spots, q: ' 폭포 ').map((s) => s.title), ['천지연폭포']);
      expect(findSpots(spots, q: '에메랄드').map((s) => s.title), ['협재해수욕장']);
    });
    test('테마는 태그에서 찾는다', () {
      final sea = findSpots(spots, theme: '바다');
      expect(sea, hasLength(2));
      expect(sea.every((s) => s.themeTags.contains('바다')), isTrue);
    });
    test('검색어와 테마를 함께 쓰면 둘 다 맞는 것만, 없으면 빈 목록', () {
      expect(findSpots(spots, q: '해돋이', theme: '바다').map((s) => s.title), ['성산일출봉']);
      expect(findSpots(spots, q: '없는이름'), isEmpty);
      expect(findSpots(const [], q: '폭포'), isEmpty);
    });
  });

  group('currentMonth', () {
    test('한국 시간으로 달을 센다 (UTC 12월 31일 16시 = 한국 1월 1일 새벽 1시)', () {
      expect(currentMonth(DateTime.utc(2026, 12, 31, 16)), 1);
      expect(currentMonth(DateTime.utc(2026, 12, 31, 14)), 12);
    });
  });

  group('formatMonths', () {
    test('해를 넘는 달도 적힌 순서 그대로', () {
      expect(formatMonths([12, 1, 2]), '12 · 1 · 2월');
    });
    test('열두 달이면 연중, 비면 빈 글자', () {
      expect(formatMonths([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]), '연중');
      expect(formatMonths([]), '');
    });
  });

  group('breweriesFor', () {
    final rows = BreweryList.fromJson(breweriesJson()).items;
    test('그 술을 빚는 곳만, 고르지 않으면 전부', () {
      expect(breweriesFor(rows, '감귤 와인').map((b) => b.name), ['시트러스']);
      expect(breweriesFor(rows, ''), rows);
      expect(breweriesFor(rows, '없는 술'), isEmpty);
    });
  });

  group('breweryPins', () {
    final rows = BreweryList.fromJson(breweriesJson()).items;
    test('술을 안 고르면 모두 focused, 고르면 그 술을 빚는 곳만', () {
      expect(breweryPins(rows, '').every((p) => p.focused), isTrue);
      final pins = breweryPins(rows, '감귤 와인');
      expect(pins.where((p) => p.focused).map((p) => p.name), ['시트러스']);
      expect(pins.length, rows.where((b) => b.lat != null && b.lng != null).length);
    });
    test('위치 없는 양조장은 지도에서 뺀다', () {
      final noLocation = Brewery.fromJson({'id': 'x', 'name': '위치 없음', 'area': '제주시', 'lat': null, 'lng': null, 'drinks': <String>[]});
      expect(breweryPins([noLocation], ''), isEmpty);
    });
  });

  group('응답 모양', () {
    test('Spot: 사진 · 출처가 null 이어도 읽는다', () {
      final spot = Spot.fromJson(spotJson());
      expect(spot.imageUrl, isNull);
      expect(spot.imageCredit, isNull);
      expect(spot.themeTags, ['오름', '바다']);
    });
    test('Brewery: 위치가 정수나 null 로 와도 읽는다', () {
      final b = Brewery.fromJson({'id': 'x', 'name': '어딘가', 'area': '제주시', 'lat': 33, 'lng': null});
      expect(b.lat, 33.0);
      expect(b.lng, isNull);
      expect(b.drinks, isEmpty);
      expect(b.town, '');
    });
    test('Product: 사진 칸은 있으면 읽고, 없으면 null', () {
      final products = Season.fromJson(seasonJson(month: 11)).products;
      expect(products.first.imageUrl, 'https://example.org/tangerine.jpg');
      expect(products.first.imageCredit, 'Wikimedia Commons · CC0');
      expect(products.last.imageUrl, isNull); // 흑돼지는 사진 없음
      expect(products.last.imageCredit, isNull);
    });
    test('Season: 꽃도 특산품도 없으면 isEmpty', () {
      expect(Season.fromJson(seasonJson(month: 7)).isEmpty, isTrue);
      expect(Season.fromJson(seasonJson(month: 4)).isEmpty, isFalse);
    });
  });

  group('resolveApiUrl', () {
    test('비어 있으면 크롬은 localhost, 에뮬레이터는 10.0.2.2', () {
      expect(resolveApiUrl('', isWeb: true), 'http://localhost:8000');
      expect(resolveApiUrl('', isWeb: false), 'http://10.0.2.2:8000');
    });
    test('크롬인데 10.0.2.2 가 적혀 있으면 localhost 로 바꾼다', () {
      expect(resolveApiUrl('http://10.0.2.2:8000', isWeb: true), 'http://localhost:8000');
      expect(resolveApiUrl('http://10.0.2.2:8000', isWeb: false), 'http://10.0.2.2:8000');
    });
    test('배포 주소는 그대로, 앞뒤 공백과 끝의 / 는 뗀다', () {
      expect(resolveApiUrl(' https://example.vercel.app/ ', isWeb: false), 'https://example.vercel.app');
    });
  });
}
