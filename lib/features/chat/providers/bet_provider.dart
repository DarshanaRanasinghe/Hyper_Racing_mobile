import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/bet_service.dart';

final betServiceProvider = Provider<BetService>((ref) {
  return BetService();
});

final betProvider = StateNotifierProvider<BetNotifier, BetState>((ref) {
  return BetNotifier(ref, ref.read(betServiceProvider));
});

class BetState {
  final bool isLoading;
  final String? betId;
  final int coinAmount;
  final String status;
  final String? errorMessage;

  const BetState({
    required this.isLoading,
    required this.betId,
    required this.coinAmount,
    required this.status,
    required this.errorMessage,
  });

  factory BetState.initial() {
    return const BetState(
      isLoading: false,
      betId: null,
      coinAmount: 0,
      status: 'pending',
      errorMessage: null,
    );
  }

  BetState copyWith({
    bool? isLoading,
    String? betId,
    int? coinAmount,
    String? status,
    String? errorMessage,
  }) {
    return BetState(
      isLoading: isLoading ?? this.isLoading,
      betId: betId ?? this.betId,
      coinAmount: coinAmount ?? this.coinAmount,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class BetNotifier extends StateNotifier<BetState> {
  final Ref _ref;
  final BetService _betService;

  BetNotifier(this._ref, this._betService) : super(BetState.initial());

  Future<String> createBet({
    required String challengerId,
    required String opponentId,
    required int coinAmount,
    required String chatId,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final betId = await _betService.createBet(
        challengerId: challengerId,
        opponentId: opponentId,
        coinAmount: coinAmount,
        chatId: chatId,
      );
      state = state.copyWith(
        isLoading: false,
        betId: betId,
        coinAmount: coinAmount,
        status: 'pending',
      );
      return betId;
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: error.toString(),
      );
      rethrow;
    }
  }

  Future<void> respondToBet({
    required String betId,
    required bool accepted,
    required String responderId,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _betService.respondToBet(
        betId: betId,
        accepted: accepted,
        responderId: responderId,
      );
      state = state.copyWith(
        isLoading: false,
        status: accepted ? 'accepted' : 'rejected',
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: error.toString(),
      );
      rethrow;
    }
  }

  void reset() {
    state = BetState.initial();
  }
}
