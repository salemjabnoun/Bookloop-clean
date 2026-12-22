import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:book_loop/app_error.dart';
import 'package:book_loop/daily_quotes.dart';

import 'package:book_loop/data.dart';
import 'package:book_loop/format.dart';
import 'package:book_loop/seed.dart';
import 'package:book_loop/screens/signup_screen.dart' show localEmailProblem;

const _owner = Person(id: 'seed_mehdi', name: 'Mehdi Trabelsi', info: 'Final year · Engineering');

Book book(String id, {BookStatus status = BookStatus.available, bool mine = false, String category = 'Novels'}) => Book(
      id: id,
      title: 'Title $id',
      author: 'Author',
      ownerPerson: _owner,
      mine: mine,
      category: category,
      condition: 'Good',
      pages: 100,
      description: '',
      spine: const Color(0xFFEFE1C9),
      asset: id,
      createdAt: DateTime.now(),
      status: status,
    );

void main() {
  test('books parse with per-viewer status and owner', () {
    final b = book('sapiens', status: BookStatus.onLoan);
    expect(b.status, BookStatus.onLoan);
    expect(b.owner, 'Mehdi');
    expect(b.coverAsset, 'assets/covers/sapiens.png');
    final mine = book('x', status: BookStatus.yours, mine: true);
    expect(mine.owner, 'You');
    expect(mine.coverAsset, isNull);
    expect(book('zikola').coverAsset, 'assets/covers/zikola.webp');
  });

  test('a fresh state has no quotes, requests or loans', () {
    final s = AppState.instance;
    expect(s.quotes, isEmpty);
    expect(s.received, isEmpty);
    expect(s.sent, isEmpty);
    expect(s.loans, isEmpty);
    expect(s.pendingReceived, 0);
  });

  test('picks only include available books from others in chosen genres', () {
    final s = AppState.instance;
    s.genres
      ..clear()
      ..add('Novels');
    s.books = [
      book('a'),
      book('b', status: BookStatus.onLoan),
      book('c', mine: true, status: BookStatus.yours),
      book('d', category: 'History'),
    ];
    expect(s.picks.map((b) => b.id), ['a']);
  });

  test('loans count days left and overdue days', () {
    final now = DateTime.now();
    final loan = Loan(
      id: 'l',
      borrowed: true,
      book: book('a', status: BookStatus.borrowedByYou),
      personRef: _owner,
      phone: '98 112 340',
      place: 'Library hall',
      lengthDays: 14,
      outAt: now.subtract(const Duration(days: 17)),
      dueAt: now.subtract(const Duration(days: 3)),
    );
    expect(loan.overdueDays, 3);
    expect(loan.length, '2 wk');
    // Demo students can't log in, so their borrowers mark the book returned.
    expect(loan.canMarkReturned, isTrue);
  });

  test('date helpers', () {
    final d = DateTime(2026, 12, 7);
    expect(dayKey(d), '2026-12-07');
    expect(dayMonth(d), '7 Dec');
    expect(longDate(d), 'Monday 7 December');
    expect(weeksLabel(14), '2 weeks');
  });

  test('every seeded book has a bundled cover file and a known category', () {
    for (final b in seedBooks) {
      final asset = book(b.$1).coverAsset;
      expect(asset, isNotNull, reason: b.$1);
      expect(File(asset!).existsSync(), isTrue, reason: asset);
      expect(AppState.allGenres, contains(b.$5), reason: b.$1);
    }
  });

  test('email syntax is checked before the server is asked', () {
    expect(localEmailProblem('lina'), isNotNull);
    expect(localEmailProblem('lina@thing'), contains('not a full domain'));
    expect(localEmailProblem('lina@gmail.com'), isNull);
  });

  test('the quote of the day changes every day and repeats for everyone', () {
    final today = quoteForDate(DateTime(2026, 12, 8));
    expect(quoteForDate(DateTime(2026, 12, 8, 23, 59)), today);
    expect(quoteForDate(DateTime(2026, 12, 9)), isNot(today));
  });

  test('Firebase errors become sentences tied to a field', () {
    final taken = AppException.from(FirebaseAuthException(code: 'email-already-in-use'));
    expect(taken.field, 'email');
    final wrong = AppException.from(FirebaseAuthException(code: 'invalid-credential'));
    expect(wrong.field, 'password');
  });
}
