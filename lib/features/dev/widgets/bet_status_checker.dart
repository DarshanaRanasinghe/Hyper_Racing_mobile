import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/services/appwrite_service.dart';
import '../../../core/services/bet_service.dart';
import '../../../core/theme/app_colors.dart';

class BetStatusChecker extends StatefulWidget {
  const BetStatusChecker({super.key});

  @override
  State<BetStatusChecker> createState() => _BetStatusCheckerState();
}

class _BetStatusCheckerState extends State<BetStatusChecker> {
  final TextEditingController _betIdController = TextEditingController();
  bool _isLoading = false;
  bool _isProcessing = false;
  appwrite_models.Document? _betDocument;
  String? _selectedWinnerId;

  Future<void> _fetchBet() async {
    final betId = _betIdController.text.trim();
    if (betId.isEmpty) {
      return;
    }

    setState(() {
      _isLoading = true;
      _betDocument = null;
      _selectedWinnerId = null;
    });

    try {
      final document = await AppwriteService.instance.databases.getDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.betsCollection,
        documentId: betId,
      );
      setState(() {
        _betDocument = document;
      });
    } on AppwriteException catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bet not found. Check the bet ID and try again.'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _forceComplete() async {
    if (_betDocument == null || _selectedWinnerId == null) return;

    final betId = _betDocument!.$id;
    final winnerId = _selectedWinnerId!;
    final challengerId = _betDocument!.data['challengerId']?.toString() ?? '';
    final opponentId = _betDocument!.data['opponentId']?.toString() ?? '';
    final coinAmount =
        int.tryParse(_betDocument!.data['coinAmount']?.toString() ?? '0') ?? 0;
    final loserId = winnerId == challengerId ? opponentId : challengerId;

    if (loserId.isEmpty || coinAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to force complete. Bet data is invalid.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await BetService().setGameResult(
        betId: betId,
        winnerId: winnerId,
        loserId: loserId,
        coinAmount: coinAmount,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Force complete successful. Result published.'),
          backgroundColor: AppColors.success,
        ),
      );
      _fetchBet();
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to force complete: ${error.toString()}'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Widget _buildField(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96.w,
            child: Text(
              '$label:',
              style: TextStyle(
                fontFamily: 'Orbitron',
                color: AppColors.textSecondary,
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _betIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Quick Bet Status Checker',
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 14.h),
          TextField(
            controller: _betIdController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Bet ID',
              labelStyle: TextStyle(color: AppColors.textSecondary),
              hintText: 'Enter bet ID',
              hintStyle: TextStyle(color: AppColors.textMuted),
              filled: true,
              fillColor: AppColors.bgSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide(color: AppColors.bgElevated),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            height: 44.h,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _fetchBet,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.black)
                  : const Text(
                      'Check Status',
                      style: TextStyle(
                        fontFamily: 'Orbitron',
                        color: Colors.black,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          if (_betDocument != null) ...[
            SizedBox(height: 18.h),
            Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildField('Bet ID', _betDocument!.$id),
                  _buildField('Challenger',
                      _betDocument!.data['challengerId']?.toString() ?? ''),
                  _buildField('Opponent',
                      _betDocument!.data['opponentId']?.toString() ?? ''),
                  _buildField('Amount',
                      _betDocument!.data['coinAmount']?.toString() ?? ''),
                  _buildField(
                      'Status', _betDocument!.data['status']?.toString() ?? ''),
                  _buildField('Winner',
                      _betDocument!.data['winnerId']?.toString() ?? 'null'),
                  _buildField('Chat ID',
                      _betDocument!.data['chatId']?.toString() ?? ''),
                  _buildField('Created At', _betDocument!.$createdAt ?? ''),
                ],
              ),
            ),
            SizedBox(height: 16.h),
            DropdownButtonFormField<String>(
              value: _selectedWinnerId,
              dropdownColor: AppColors.bgCard,
              decoration: InputDecoration(
                labelText: 'Winner selector',
                labelStyle: TextStyle(color: AppColors.textSecondary),
                filled: true,
                fillColor: AppColors.bgSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide(color: AppColors.bgElevated),
                ),
              ),
              items: [
                if (_betDocument?.data['challengerId'] != null)
                  DropdownMenuItem(
                    value: _betDocument!.data['challengerId']?.toString(),
                    child: Text(
                      'Challenger',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                if (_betDocument?.data['opponentId'] != null)
                  DropdownMenuItem(
                    value: _betDocument!.data['opponentId']?.toString(),
                    child: Text(
                      'Opponent',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedWinnerId = value;
                });
              },
            ),
            SizedBox(height: 14.h),
            SizedBox(
              height: 44.h,
              child: ElevatedButton(
                onPressed: _isProcessing || _selectedWinnerId == null
                    ? null
                    : _forceComplete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: _isProcessing
                    ? const CircularProgressIndicator(color: Colors.black)
                    : const Text(
                        'Force Complete',
                        style: TextStyle(
                          fontFamily: 'Orbitron',
                          color: Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
