import 'package:material_ui/material_ui.dart';
import 'package:my_expense/_index.g.dart';
import 'package:my_expense/utils/icon/my_ionicons.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

class UserChangePassword extends StatefulWidget {
  const UserChangePassword({super.key});

  @override
  State<UserChangePassword> createState() => _UserChangePasswordState();
}

class _UserChangePasswordState extends State<UserChangePassword> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final UserHTTPService _userHttp = UserHTTPService();
  final TextEditingController _currentPassword = TextEditingController();
  final TextEditingController _newPassword = TextEditingController();
  final TextEditingController _retypeNewPassword = TextEditingController();

  late UsersMeModel _userMe;

  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showRetypeNewPassword = false;

  @override
  void initState() {
    super.initState();

    _showCurrentPassword = false;
    _showNewPassword = false;
    _showRetypeNewPassword = false;

    _userMe = UserSharedPreferences.getUserMe();
  }

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _retypeNewPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Center(child: Text("Change Password")),
        leading: IconButton(
          onPressed: () {
            Navigator.maybePop(context, false);
          },
          icon: Icon(
            MyIonicons(MyIoniconsData.close).data,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: double.infinity,
                      color: secondaryDark,
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: <Widget>[
                          PointerInterceptor(
                            child: TextFormField(
                              controller: _currentPassword,
                              cursorColor: primaryLight,
                              decoration: InputDecoration(
                                labelText: "Current Password",
                                labelStyle: const TextStyle(
                                  color: primaryLight
                                ),
                                icon: Icon(MyIonicons(MyIoniconsData.lock_closed_outline).data),
                                border: const UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: secondaryBackground,
                                    width: 1.0
                                  ),
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    (_showCurrentPassword
                                      ? MyIonicons(MyIoniconsData.eye_off_outline).data
                                      : MyIonicons(MyIoniconsData.eye_off_outline).data
                                    ),
                                    color: secondaryLight,
                                  ),
                                  onPressed: (() {
                                    setState(() {
                                      _showCurrentPassword = !_showCurrentPassword;
                                    });
                                  }),
                                ),
                              ),
                              obscureText: (!_showCurrentPassword),
                            ),
                          ),
                          const SizedBox(
                            height: 10,
                          ),
                          PointerInterceptor(
                            child: TextFormField(
                              controller: _newPassword,
                              cursorColor: primaryLight,
                              decoration: InputDecoration(
                                labelText: "New Password",
                                labelStyle: const TextStyle(
                                  color: primaryLight
                                ),
                                icon: Icon(MyIonicons(MyIoniconsData.lock_closed_outline).data),
                                border: const UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: secondaryBackground,
                                    width: 1.0
                                  ),
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    (_showNewPassword
                                      ? MyIonicons(MyIoniconsData.eye_off_outline).data
                                      : MyIonicons(MyIoniconsData.eye_off_outline).data
                                    ),
                                    color: secondaryLight,
                                  ),
                                  onPressed: (() {
                                    setState(() {
                                      _showNewPassword = !_showNewPassword;
                                    });
                                  }),
                                ),
                              ),
                              obscureText: (!_showNewPassword),
                            ),
                          ),
                          const SizedBox(
                            height: 10,
                          ),
                          PointerInterceptor(
                            child: TextFormField(
                              controller: _retypeNewPassword,
                              cursorColor: primaryLight,
                              decoration: InputDecoration(
                                labelText: "Retype New Password",
                                labelStyle: const TextStyle(
                                  color: primaryLight
                                ),
                                icon: Icon(MyIonicons(MyIoniconsData.lock_closed_outline).data),
                                border: const UnderlineInputBorder(
                                  borderSide: BorderSide(
                                    color: secondaryBackground,
                                    width: 1.0
                                  ),
                                ),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    ( _showRetypeNewPassword
                                      ? MyIonicons(MyIoniconsData.eye_off_outline).data
                                      : MyIonicons(MyIoniconsData.eye_off_outline).data
                                    ),
                                    color: secondaryLight,
                                  ),
                                  onPressed: (() {
                                    setState(() {
                                      _showRetypeNewPassword = !_showRetypeNewPassword;
                                    });
                                  }),
                                ),
                              ),
                              obscureText: (!_showRetypeNewPassword),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(10),
                      child: MaterialButton(
                        minWidth: double.infinity,
                        onPressed: (() async {
                          await _updatePassword().then((value) async {
                            if (context.mounted) {
                              // showed that we already success update the password
                              await ShowMyDialog(
                                cancelEnabled: false,
                                confirmText: "OK",
                                confirmColor: accentColors[0],
                                dialogTitle: "Updated",
                                dialogText: "Password update successfully."
                              ).show(context);
                            }
                          }).onError((error, stackTrace) async {
                            // print the error
                            Log.error(
                              message: "Error when update password",
                              error: error,
                              stackTrace: stackTrace,
                            );

                            if (context.mounted) {
                              // show the error dialog
                              await ShowMyDialog(
                                cancelEnabled: false,
                                confirmText: "OK",
                                dialogTitle: "Error Update",
                                dialogText: "Error when update password.")
                              .show(context);
                            }
                          });
                        }),
                        color: accentColors[0],
                        height: 50,
                        child: const Text("Change Password"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Future<void> _updatePassword() async {
    // check if all is already filled or not?
    String strCurrentPassword = _currentPassword.text;
    String strNewPassword = _newPassword.text;
    String strRetypeNewPassword = _retypeNewPassword.text;

    if (strCurrentPassword.trim().isNotEmpty &&
        strNewPassword.trim().isNotEmpty &&
        strRetypeNewPassword.trim().isNotEmpty) {
      // got data, now check if the newPassword and the retypeNewPasssword is
      // the same value or not?
      if (strNewPassword == strRetypeNewPassword) {
        // new password match, now call the api for updating the password.
        // before that we should show the loader
        LoadingScreen.instance().show(context: context);

        await _userHttp.updatePassword(
          userName: _userMe.username,
          oldPassword: strCurrentPassword,
          newPassword: strNewPassword,
        ).onError((error, stackTrace) {
          Log.error(
            message: "Error when update password",
            error: error,
            stackTrace: stackTrace,
          );

          ErrorModel err = parseErrorMessage(error.toString());
          throw Exception(err.message);
        }).whenComplete(() {
          // remove the loading screen
          LoadingScreen.instance().hide();
        });
      } else {
        throw Exception("New Password didn't match");
      }
    } else {
      throw Exception("Please fill the missing fields information");
    }
  }
}
