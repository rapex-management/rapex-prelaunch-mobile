import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../services/referral_service.dart';
import '../models/user.dart';
import 'qr_scanner_screen.dart';

class ReferralInputScreen extends StatefulWidget {
  final bool isFromRegistration;
  final String? currentUserId;

  const ReferralInputScreen({
    Key? key,
    this.isFromRegistration = false,
    this.currentUserId,
  }) : super(key: key);

  @override
  State<ReferralInputScreen> createState() => _ReferralInputScreenState();
}

class _ReferralInputScreenState extends State<ReferralInputScreen>
    with TickerProviderStateMixin {
  final TextEditingController _codeController = TextEditingController();
  final ReferralService _referralService = ReferralService();
  
  bool _isLoading = false;
  bool _isValidCode = false;
  String? _errorMessage;
  User? _referrer;

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _validateReferralCode(String code) async {
    if (code.isEmpty) {
      setState(() {
        _isValidCode = false;
        _errorMessage = null;
        _referrer = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final referrer = await _referralService.validateReferralCode(code);
      setState(() {
        _isLoading = false;
        _isValidCode = referrer != null;
        _referrer = referrer;
        _errorMessage = referrer == null ? 'Invalid referral code' : null;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isValidCode = false;
        _errorMessage = 'Error validating code';
        _referrer = null;
      });
    }
  }

  Future<void> _scanQRCode() async {
    try {
      final String? scannedCode = await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const QRScannerScreen()),
      );

      if (scannedCode != null) {
        _codeController.text = scannedCode;
        await _validateReferralCode(scannedCode);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to scan QR code: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _submitReferralCode() async {
    if (!_isValidCode || widget.currentUserId == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _referralService.createReferral(
        referrerCode: _codeController.text.trim().toUpperCase(),
        referredUserId: widget.currentUserId!,
      );

      if (success) {
        // Since user is already verified (post OTP), immediately process the reward
        print('User is already verified, processing referral reward immediately...');
        final rewardProcessed = await _referralService.processReferralReward(widget.currentUserId!);
        
        if (rewardProcessed) {
          print('Referral reward processed successfully - 5 RPX credited to referrer');
        } else {
          print('Warning: Referral created but reward processing failed');
        }

        Navigator.of(context).pop({
          'success': true,
          'referrerCode': _codeController.text.trim().toUpperCase(),
          'referrerName': _referrer?.fullName,
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to apply referral code';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  void _skip() {
    Navigator.of(context).pop({'success': false, 'skipped': true});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.primaryGradient,
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Back button
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Title
                    const Text(
                      'Referral Code',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    
                    const SizedBox(height: 10),
                    
                    Text(
                      widget.isFromRegistration 
                        ? 'Enter a referral code to get bonus rewards!'
                        : 'Add a referral code to unlock rewards',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                    
                    const SizedBox(height: 40),
                    
                    // Main content
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(30),
                        child: Column(
                          children: [
                            // QR Scanner option
                            Container(
                              width: double.infinity,
                              height: 60,
                              child: ElevatedButton.icon(
                                onPressed: _isLoading ? null : _scanQRCode,
                                icon: const Icon(Icons.qr_code_scanner),
                                label: const Text(
                                  'Scan QR Code',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppConstants.primaryColor,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  elevation: 3,
                                ),
                              ),
                            ),
                            
                            const SizedBox(height: 30),
                            
                            // Divider with "OR" text
                            Row(
                              children: [
                                const Expanded(child: Divider()),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 20),
                                  child: Text(
                                    'OR',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const Expanded(child: Divider()),
                              ],
                            ),
                            
                            const SizedBox(height: 30),
                            
                            // Manual input section
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Enter Referral Code',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            
                            const SizedBox(height: 15),
                            
                            // Code input field
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: _isValidCode 
                                    ? Colors.green 
                                    : (_errorMessage != null ? Colors.red : Colors.grey[300]!),
                                  width: 2,
                                ),
                              ),
                              child: TextField(
                                controller: _codeController,
                                onChanged: (value) {
                                  if (value.length == 8) {
                                    _validateReferralCode(value.toUpperCase());
                                  } else {
                                    setState(() {
                                      _isValidCode = false;
                                      _errorMessage = null;
                                      _referrer = null;
                                    });
                                  }
                                },
                                textCapitalization: TextCapitalization.characters,
                                maxLength: 8,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 2,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'XXXXXXXX',
                                  hintStyle: TextStyle(
                                    color: Colors.grey[400],
                                    letterSpacing: 2,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.all(20),
                                  counterText: '',
                                  suffixIcon: _isLoading
                                    ? const Padding(
                                        padding: EdgeInsets.all(15),
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      )
                                    : _isValidCode
                                      ? const Icon(Icons.check_circle, color: Colors.green)
                                      : _errorMessage != null
                                        ? const Icon(Icons.error, color: Colors.red)
                                        : null,
                                ),
                              ),
                            ),
                            
                            // Error or success message
                            if (_errorMessage != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(color: Colors.red, fontSize: 14),
                                ),
                              ),
                            
                            if (_isValidCode && _referrer != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 15),
                                child: Container(
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: Colors.green[50],
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.green[200]!),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.person, color: Colors.green),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Valid referral code!',
                                              style: TextStyle(
                                                color: Colors.green,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              'Referred by: ${_referrer!.fullName}',
                                              style: const TextStyle(
                                                color: Colors.green,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            
                            const Spacer(),
                            
                            // Action buttons
                            Column(
                              children: [
                                // Apply referral button
                                if (_isValidCode)
                                  Container(
                                    width: double.infinity,
                                    height: 55,
                                    child: ElevatedButton(
                                      onPressed: _isLoading ? null : _submitReferralCode,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppConstants.primaryColor,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(15),
                                        ),
                                        elevation: 3,
                                      ),
                                      child: _isLoading
                                        ? const CircularProgressIndicator(color: Colors.white)
                                        : const Text(
                                            'Apply Referral Code',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                    ),
                                  ),
                                
                                const SizedBox(height: 15),
                                
                                // Skip button
                                if (widget.isFromRegistration)
                                  TextButton(
                                    onPressed: _isLoading ? null : _skip,
                                    child: Text(
                                      'Skip for now',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}