import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class EmailService {
  static const String _emailHost = 'smtp.gmail.com';
  static const int _emailPort = 587;
  static const String _emailUsername = 'rapex.management@gmail.com';
  static const String _emailPassword = 'heyz zhjy snws bglt'; // App password

  static SmtpServer? _smtpServer;

  // Initialize SMTP server
  static SmtpServer _getSmtpServer() {
    _smtpServer ??= SmtpServer(
      _emailHost,
      port: _emailPort,
      username: _emailUsername,
      password: _emailPassword,
      ignoreBadCertificate: false,
      ssl: false,
      allowInsecure: true,
    );
    return _smtpServer!;
  }

  // Send OTP email
  static Future<bool> sendOTPEmail({
    required String toEmail,
    required String otpCode,
    required String userName,
  }) async {
    try {
      final smtpServer = _getSmtpServer();

      // Create email message
      final message = Message()
        ..from = Address(_emailUsername, 'Rapex Admin')
        ..recipients.add(toEmail)
        ..subject = 'Verify Your Rapex Account - OTP Code'
        ..html = _buildOTPEmailTemplate(userName, otpCode);

      // Send email
      final sendReport = await send(message, smtpServer);
      print('OTP email sent successfully: ${sendReport.toString()}');
      return true;

    } catch (e) {
      print('Failed to send OTP email: $e');
      return false;
    }
  }

  // Send welcome email after successful verification
  static Future<bool> sendWelcomeEmail({
    required String toEmail,
    required String userName,
  }) async {
    try {
      final smtpServer = _getSmtpServer();

      final message = Message()
        ..from = Address(_emailUsername, 'Rapex Admin')
        ..recipients.add(toEmail)
        ..subject = 'Welcome to Rapex! Account Verified Successfully'
        ..html = _buildWelcomeEmailTemplate(userName);

      final sendReport = await send(message, smtpServer);
      print('Welcome email sent successfully: ${sendReport.toString()}');
      return true;

    } catch (e) {
      print('Failed to send welcome email: $e');
      return false;
    }
  }

  // Build OTP email template
  static String _buildOTPEmailTemplate(String userName, String otpCode) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <style>
            body { font-family: Arial, sans-serif; margin: 0; padding: 20px; background-color: #f5f5f5; }
            .container { max-width: 600px; margin: 0 auto; background: white; border-radius: 10px; overflow: hidden; box-shadow: 0 4px 10px rgba(0,0,0,0.1); }
            .header { background: linear-gradient(135deg, #ff6b35, #8b5cf6); padding: 30px; text-align: center; }
            .header h1 { color: white; margin: 0; font-size: 24px; }
            .content { padding: 30px; }
            .otp-code { background: #f8f9fa; border: 2px dashed #8b5cf6; border-radius: 8px; padding: 20px; text-align: center; margin: 20px 0; }
            .otp-code h2 { color: #8b5cf6; font-size: 32px; margin: 0; letter-spacing: 8px; }
            .footer { background: #f8f9fa; padding: 20px; text-align: center; color: #666; font-size: 12px; }
        </style>
    </head>
    <body>
        <div class="container">
            <div class="header">
                <h1>🚀 Rapex Verification</h1>
            </div>
            <div class="content">
                <h2>Hello $userName!</h2>
                <p>Welcome to Rapex! To complete your account registration, please verify your email address using the OTP code below:</p>
                
                <div class="otp-code">
                    <p style="margin: 0; color: #666; font-size: 14px;">Your OTP Code</p>
                    <h2>$otpCode</h2>
                </div>
                
                <p><strong>Important:</strong></p>
                <ul>
                    <li>This code will expire in <strong>30 minutes</strong></li>
                    <li>This code can only be used <strong>once</strong></li>
                    <li>Do not share this code with anyone</li>
                </ul>
                
                <p>If you didn't create a Rapex account, please ignore this email.</p>
                
                <p>Best regards,<br>The Rapex Team</p>
            </div>
            <div class="footer">
                <p>© 2025 Rapex. All rights reserved.</p>
                <p>Need help? Contact us at rapex.management@gmail.com</p>
            </div>
        </div>
    </body>
    </html>
    ''';
  }

  // Build welcome email template
  static String _buildWelcomeEmailTemplate(String userName) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="UTF-8">
        <style>
            body { font-family: Arial, sans-serif; margin: 0; padding: 20px; background-color: #f5f5f5; }
            .container { max-width: 600px; margin: 0 auto; background: white; border-radius: 10px; overflow: hidden; box-shadow: 0 4px 10px rgba(0,0,0,0.1); }
            .header { background: linear-gradient(135deg, #ff6b35, #8b5cf6); padding: 30px; text-align: center; }
            .header h1 { color: white; margin: 0; font-size: 24px; }
            .content { padding: 30px; }
            .success-badge { background: #10b981; color: white; border-radius: 20px; padding: 10px 20px; display: inline-block; margin: 10px 0; }
            .footer { background: #f8f9fa; padding: 20px; text-align: center; color: #666; font-size: 12px; }
        </style>
    </head>
    <body>
        <div class="container">
            <div class="header">
                <h1>🎉 Welcome to Rapex!</h1>
            </div>
            <div class="content">
                <div class="success-badge">✓ Account Verified Successfully</div>
                
                <h2>Hello $userName!</h2>
                <p>Congratulations! Your Rapex account has been successfully verified and is now active.</p>
                
                <p>You can now:</p>
                <ul>
                    <li>Access your Rapex wallet</li>
                    <li>Start earning and managing RPX tokens</li>
                    <li>Explore all premium features</li>
                    <li>Connect with the Rapex community</li>
                </ul>
                
                <p>Thank you for joining Rapex. We're excited to have you on board!</p>
                
                <p>Best regards,<br>The Rapex Team</p>
            </div>
            <div class="footer">
                <p>© 2025 Rapex. All rights reserved.</p>
                <p>Need help? Contact us at rapex.management@gmail.com</p>
            </div>
        </div>
    </body>
    </html>
    ''';
  }
}
