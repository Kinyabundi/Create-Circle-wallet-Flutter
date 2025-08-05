package com.example.circle_wallet_test

import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import circle.programmablewallet.sdk.WalletSdk
import circle.programmablewallet.sdk.api.ApiError
import circle.programmablewallet.sdk.api.Callback
import circle.programmablewallet.sdk.api.SocialCallback
import circle.programmablewallet.sdk.api.Callback2
import circle.programmablewallet.sdk.api.ExecuteWarning
import circle.programmablewallet.sdk.result.ExecuteResult
import circle.programmablewallet.sdk.result.LoginResult
import circle.programmablewallet.sdk.api.SocialProvider
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class MainActivity: FlutterActivity() {
    private val CHANNEL = "circle_wallet_sdk"
    private lateinit var methodChannel: MethodChannel
    private val mainScope = CoroutineScope(Dispatchers.Main)

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel.setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "initSdk" -> {
                initSdk(call, result)
            }
            "getDeviceId" -> {
                getDeviceId(result)
            }
            "performSocialLogin" -> {
                performSocialLogin(call, result)
            }
            "execute" -> {
                executeWalletOperation(call, result)
            }
            "setBiometricsPin" -> {
                setBiometricsPin(call, result)
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    private fun initSdk(call: MethodCall, result: MethodChannel.Result) {
        try {
            val endpoint = call.argument<String>("endpoint") ?: ""
            val appId = call.argument<String>("appId") ?: ""
            
            // Initialize Circle SDK
            val configuration = WalletSdk.Configuration(endpoint, appId)
            
            WalletSdk.init(applicationContext, configuration)
            
            result.success(true)
            
            // Send initialization event to Flutter
            val eventData = hashMapOf<String, Any>("event" to "sdkInitialized")
            methodChannel.invokeMethod("onEvent", eventData)
            
        } catch (e: Exception) {
            result.error("INIT_ERROR", e.message, null)
        }
    }

    private fun getDeviceId(result: MethodChannel.Result) {
        try {
            // Get device ID from Circle SDK
            val deviceId = WalletSdk.getDeviceId(applicationContext)
            result.success(deviceId)
        } catch (e: Exception) {
            result.error("DEVICE_ID_ERROR", e.message, null)
        }
    }

    private fun performSocialLogin(call: MethodCall, result: MethodChannel.Result) {
        try {
            val provider = call.argument<String>("provider") ?: ""
            val deviceToken = call.argument<String>("deviceToken") ?: ""
            val deviceEncryptionKey = call.argument<String>("deviceEncryptionKey") ?: ""
            
            // Perform social login with Circle SDK
            val socialProvider = when(provider.lowercase()) {
                "google" -> SocialProvider.Google
                "facebook" -> SocialProvider.Facebook
                "apple" -> SocialProvider.Apple
                else -> SocialProvider.Google
            }
            
            WalletSdk.performLogin(
                this,
                socialProvider,
                deviceToken,
                deviceEncryptionKey,
                object : SocialCallback<LoginResult> {
                    override fun onResult(loginResult: LoginResult) {
                        mainScope.launch {
                            val response = hashMapOf<String, Any>(
                                "userToken" to (loginResult.userToken ?: ""),
                                "encryptionKey" to (loginResult.encryptionKey ?: ""),
                                "refreshToken" to (loginResult.refreshToken ?: "")
                            )
                            result.success(response)
                        }
                    }

                    override fun onError(error: Throwable) {
                        mainScope.launch {
                            result.error("LOGIN_ERROR", error.message, null)
                        }
                    }
                }
            )
        } catch (e: Exception) {
            result.error("LOGIN_ERROR", e.message, null)
        }
    }

    private fun executeWalletOperation(call: MethodCall, result: MethodChannel.Result) {
        try {
            val userToken = call.argument<String>("userToken") ?: ""
            val encryptionKey = call.argument<String>("encryptionKey") ?: ""
            val challengeIds = call.argument<List<String>>("challengeIds") ?: emptyList()
            
            // Log the execution attempt
            android.util.Log.d("CircleSDK", "Executing wallet operation with ${challengeIds.size} challenges")
            
            // Execute wallet operation with Circle SDK
            WalletSdk.execute(
                this,
                userToken,
                encryptionKey,
                challengeIds.toTypedArray(),
                object : Callback<ExecuteResult> {
                    override fun onResult(executeResult: ExecuteResult) {
                        android.util.Log.d("CircleSDK", "Execute result: ${executeResult.resultType.name}")
                        mainScope.launch {
                            val response = hashMapOf<String, Any>(
                                "resultType" to executeResult.resultType.name,
                                "status" to executeResult.status.name,
                                "signature" to (executeResult.data.signature ?: ""),
                                "challenges" to challengeIds
                            )
                            result.success(response)
                            
                            // Notify Flutter of successful execution
                            val eventData = hashMapOf<String, Any>(
                                "event" to "executeComplete",
                                "status" to executeResult.status.name
                            )
                            methodChannel.invokeMethod("onEvent", eventData)
                        }
                    }

                    override fun onError(error: Throwable): Boolean {
                        android.util.Log.e("CircleSDK", "Execute error: ${error.message}", error)
                        mainScope.launch {
                            result.error("EXECUTE_ERROR", error.message, null)
                            
                            // Notify Flutter of error
                            val eventData = hashMapOf<String, Any>(
                                "event" to "executeError",
                                "error" to (error.message ?: "Unknown error")
                            )
                            methodChannel.invokeMethod("onEvent", eventData)
                        }
                        return true // Handle error gracefully
                    }

                    override fun onWarning(warning: ExecuteWarning, result: ExecuteResult?): Boolean {
                        android.util.Log.w("CircleSDK", "Execute warning: ${warning.name}")
                        mainScope.launch {
                            val eventData = hashMapOf<String, Any>(
                                "event" to "executeWarning",
                                "warning" to warning.name
                            )
                            methodChannel.invokeMethod("onEvent", eventData)
                        }
                        return true // Continue execution despite warning
                    }
                }
            )
        } catch (e: Exception) {
            android.util.Log.e("CircleSDK", "Execute exception: ${e.message}", e)
            result.error("EXECUTE_ERROR", e.message, null)
        }
    }

    private fun setBiometricsPin(call: MethodCall, result: MethodChannel.Result) {
        try {
            val userToken = call.argument<String>("userToken") ?: ""
            val encryptionKey = call.argument<String>("encryptionKey") ?: ""
            
            // Set biometrics PIN with Circle SDK
            WalletSdk.setBiometricsPin(
                this,
                userToken,
                encryptionKey,
                object : Callback<ExecuteResult> {
                    override fun onResult(biometricsResult: ExecuteResult) {
                        mainScope.launch {
                            result.success(true)
                        }
                    }

                    override fun onError(error: Throwable): Boolean {
                        mainScope.launch {
                            result.error("BIOMETRICS_ERROR", error.message, null)
                        }
                        return false
                    }

                    override fun onWarning(warning: ExecuteWarning, result: ExecuteResult?): Boolean {
                        return false
                    }
                }
            )
        } catch (e: Exception) {
            result.error("BIOMETRICS_ERROR", e.message, null)
        }
    }


}