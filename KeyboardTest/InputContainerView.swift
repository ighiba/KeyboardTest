//
//  InputContainerView.swift
//  KeyboardTest
//
//  Created by Assistant on 28.08.2025.
//

import UIKit

final class InputContainerView: UIView {

  let textField: UITextField = {
    let tf = UITextField()
    tf.translatesAutoresizingMaskIntoConstraints = false
    tf.placeholder = "Message"
    tf.borderStyle = .roundedRect
    return tf
  }()

  let actionButton: UIButton = {
    let button = UIButton(type: .system)
    button.translatesAutoresizingMaskIntoConstraints = false
    button.setTitle("Send", for: .normal)
    return button
  }()

  private let contentContainer = UIView()
  private let underlayView = UIView()
  private var underlayHeightConstraint: NSLayoutConstraint?
  private var textFieldBottomConstraint: NSLayoutConstraint?
  private var actionButtonBottomConstraint: NSLayoutConstraint?
  private let baseHeight: CGFloat = 52
  private var isKeyboardVisible: Bool = false

  override init(frame: CGRect) {
    super.init(frame: frame)
    setup()
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
    setup()
  }

  private func setup() {
    backgroundColor = .red.withAlphaComponent(0.3)

    // Underlay fills area below input up to bottom edge
    underlayView.translatesAutoresizingMaskIntoConstraints = false
    underlayView.backgroundColor = UIColor.blue.withAlphaComponent(0.9)
    addSubview(underlayView)

    contentContainer.translatesAutoresizingMaskIntoConstraints = false
    addSubview(contentContainer)
    NSLayoutConstraint.activate([
      underlayView.topAnchor.constraint(equalTo: topAnchor),
      underlayView.leadingAnchor.constraint(equalTo: leadingAnchor),
      underlayView.trailingAnchor.constraint(equalTo: trailingAnchor),


      contentContainer.topAnchor.constraint(equalTo: topAnchor),
      contentContainer.leadingAnchor.constraint(equalTo: leadingAnchor),
      contentContainer.trailingAnchor.constraint(equalTo: trailingAnchor),
      contentContainer.bottomAnchor.constraint(equalTo: bottomAnchor)
    ])

    let underlayBottom = underlayView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: currentSafeAreaBottom())
    underlayBottom.isActive = true
    underlayHeightConstraint = underlayBottom

    contentContainer.addSubview(actionButton)
    contentContainer.addSubview(textField)

    textField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    actionButton.setContentHuggingPriority(.required, for: .horizontal)
    actionButton.setContentCompressionResistancePriority(.required, for: .horizontal)


    NSLayoutConstraint.activate([
      actionButton.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor, constant: -12),
      actionButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 36),
      actionButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),

      textField.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor, constant: 12),
      textField.trailingAnchor.constraint(equalTo: actionButton.leadingAnchor, constant: -8),
      textField.topAnchor.constraint(equalTo: contentContainer.topAnchor, constant: 8),
      textField.heightAnchor.constraint(greaterThanOrEqualToConstant: 36)
    ])

    observeKeyboard()
    // Initial placement when keyboard is hidden
    self.transform = CGAffineTransform(translationX: 0, y: -currentSafeAreaBottom())
  }

  override var intrinsicContentSize: CGSize {
    CGSize(width: UIView.noIntrinsicMetric, height: baseHeight)
  }

  override func safeAreaInsetsDidChange() {
    super.safeAreaInsetsDidChange()
    applySafeAreaPadding()
    // Keep transform in sync with new safe-area when keyboard is hidden
    if !isKeyboardVisible {
      self.transform = CGAffineTransform(translationX: 0, y: -currentSafeAreaBottom())
    }
    // Update underlay height to match current bottom safe area
    underlayHeightConstraint?.constant = currentSafeAreaBottom()
  }

  private func currentSafeAreaBottom() -> CGFloat {
    if let window = self.window {
      return window.safeAreaInsets.bottom
    }
    return 0
  }
  
  private func applySafeAreaPadding() {
    // Fixed height mode: keep constants at -8, do not adjust for safe area or keyboard
    textFieldBottomConstraint?.constant = -8
    actionButtonBottomConstraint?.constant = -8
  }

  private func currentBottomInsetPadding() -> CGFloat {
    return isKeyboardVisible ? 0 : currentSafeAreaBottom()
  }

  private func observeKeyboard() {
    NotificationCenter.default.addObserver(self, selector: #selector(handleKeyboardChange(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(handleKeyboardHide(_:)), name: UIResponder.keyboardWillHideNotification, object: nil)
  }

  @objc private func handleKeyboardChange(_ notification: Notification) {
    // Track visibility if needed, but don't change intrinsic size or constraints
    guard let window = self.window,
          let userInfo = notification.userInfo,
          let endFrameValue = userInfo[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue
    else { return }
    let endFrame = endFrameValue.cgRectValue
    let windowBounds = window.bounds
    let coveredHeight = max(0, windowBounds.height - endFrame.minY)
    let accessoryHeight = baseHeight
    let keyboardHeight = max(0, coveredHeight - accessoryHeight)
    isKeyboardVisible = keyboardHeight > 1
    animateContentTransform(userInfo)
  }

  @objc private func handleKeyboardHide(_ notification: Notification) {
    isKeyboardVisible = false
    animateContentTransform(notification.userInfo)
  }

  private func animateContentTransform(_ userInfo: [AnyHashable: Any]?) {
    let target: CGAffineTransform = isKeyboardVisible ? .identity : CGAffineTransform(translationX: 0, y: -currentSafeAreaBottom())
    let duration = (userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? NSNumber)?.doubleValue ?? 0.25
    let curveRaw = (userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? NSNumber)?.intValue ?? 7
    let options = UIView.AnimationOptions(rawValue: UInt(curveRaw << 16))
    UIView.animate(withDuration: duration, delay: 0, options: [options, .beginFromCurrentState]) {
      self.transform = target
    }
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }
}


