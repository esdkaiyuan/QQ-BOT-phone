import UIKit
import Flutter
import BackgroundTasks

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {

    private let BACKGROUND_TASK_IDENTIFIER = "com.qqbot_flutter.bot_task"

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        // Register background task
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: BACKGROUND_TASK_IDENTIFIER,
            using: nil
        ) { task in
            self.handleBackgroundTask(task: task as! BGProcessingTask)
        }

        // Setup method channel for background service control
        let controller = window?.rootViewController as? FlutterViewController
        let channel = FlutterMethodChannel(
            name: "com.qqbot_flutter/background_service",
            binaryMessenger: controller!.binaryMessenger
        )

        channel.setMethodCallHandler { [weak self] (call, result) in
            switch call.method {
            case "startBackgroundTask":
                self?.scheduleBackgroundTask()
                result.success(true)
            case "stopBackgroundTask":
                BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: self!.BACKGROUND_TASK_IDENTIFIER)
                result.success(true)
            case "isBackgroundAllowed":
                result.success(true)
            case "openAppSettings":
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
                result.success(true)
            default:
                result.notImplemented()
            }
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    /// Schedule a background task for iOS
    private func scheduleBackgroundTask() {
        let request = BGProcessingTaskRequest(identifier: BACKGROUND_TASK_IDENTIFIER)
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false
        request.earliestBeginDate = Date(timeIntervalSinceNow: 60)

        do {
            try BGTaskScheduler.shared.submit(request)
            print("Background task scheduled")
        } catch {
            print("Failed to schedule background task: \(error)")
        }
    }

    /// Handle the background task
    private func handleBackgroundTask(task: BGProcessingTask) {
        // Schedule next task
        scheduleBackgroundTask()

        // Perform the bot task
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1

        let operation = BotBackgroundOperation()
        task.expirationHandler = {
            queue.cancelAllOperations()
        }

        operation.completionBlock = {
            task.setTaskCompleted(success: !operation.isCancelled)
        }

        queue.addOperation(operation)
    }

    // Handle background app refresh
    override func application(
        _ application: UIApplication,
        performFetchWithCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        // Called when the system wakes the app for background refresh
        completionHandler(.newData)
    }
}
