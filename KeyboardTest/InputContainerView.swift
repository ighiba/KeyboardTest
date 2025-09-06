import UIKit

final class InputContainerView: UIView {

  let textField: UITextField = {
    let textField = UITextField()
    textField.placeholder = "Message"
    textField.borderStyle = .roundedRect
    return textField
  }()

  let actionButton: UIButton = {
    let button = UIButton(type: .system)
    button.setTitle("Send", for: .normal)
    return button
  }()
  
  private let baseHeight: CGFloat = 52
  private var isKeyboardVisible: Bool = false
  private var currentBottomPadding: CGFloat = 0
  private var isOrientationChanging: Bool = false
  private var frozenKeyboardVisible: Bool = false
  private var suppressKeyboardUntilMatch: Bool = false
  
  private var animator: UIViewPropertyAnimator?
  
  private let contentContainer = UIView()
  private let underlayView = UIView()
  
  override var intrinsicContentSize: CGSize {
    CGSize(width: UIView.noIntrinsicMetric, height: baseHeight + currentBottomPadding)
  }

  override init(frame: CGRect) {
    super.init(frame: frame)
    setupUI()
    setupObservers()
  }
  
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }
  
  deinit {
    NotificationCenter.default.removeObserver(self)
  }
  
  private func setupUI() {
    underlayView.backgroundColor = UIColor.red.withAlphaComponent(0.5)

    currentBottomPadding = currentSafeAreaBottom()

    addSubview(underlayView)
    addSubview(contentContainer)
    contentContainer.addSubview(actionButton)
    contentContainer.addSubview(textField)
  }
  
  private func setupObservers() {
    NotificationCenter.default.addObserver(self, selector: #selector(handleKeyboardWillChange(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
  }
  
  override func didMoveToWindow() {
    super.didMoveToWindow()
    if !isKeyboardVisible && window != nil {
      currentBottomPadding = currentSafeAreaBottom()
      setNeedsLayout()
    }
  }
  
  override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    if !isKeyboardVisible && !isOrientationChanging {
      currentBottomPadding = currentSafeAreaBottom()
      setNeedsLayout()
    }
  }
  
  override func safeAreaInsetsDidChange() {
    super.safeAreaInsetsDidChange()
    // When keyboard hidden, keep content above bottom safe area
    if !isKeyboardVisible {
      currentBottomPadding = currentSafeAreaBottom()
      setNeedsLayout()
    }
  }
  
  override func layoutSubviews() {
    super.layoutSubviews()
    updateLayout()
  }
  
  private func updateLayout() {
    underlayView.frame = bounds
    
    // Content pinned to bottom with optional padding when keyboard hidden
    let containerY = bounds.height - baseHeight - currentBottomPadding
    contentContainer.frame = CGRect(
      x: 0,
      y: max(0, containerY),
      width: bounds.width,
      height: baseHeight
    )

    // Manual layout for text field and button
    let horizontalPadding: CGFloat = 12
    let verticalPaddingTop: CGFloat = 8
    let verticalPaddingBottom: CGFloat = 8
    let buttonWidth: CGFloat = 40
    let buttonHeight: CGFloat = 34
    let containerBounds = contentContainer.bounds

    let buttonX = containerBounds.width - horizontalPadding - buttonWidth
    let buttonY = containerBounds.height - verticalPaddingBottom - buttonHeight
    actionButton.frame = CGRect(
      x: max(0, buttonX),
      y: max(0, buttonY),
      width: buttonWidth,
      height: buttonHeight
    )

    let textX = horizontalPadding
    let textY = verticalPaddingTop
    let textRight = actionButton.frame.minX - 8
    let textWidth = max(0, textRight - textX)
    let textHeight = max(36, containerBounds.height - verticalPaddingTop - verticalPaddingBottom)
    textField.frame = CGRect(
      x: textX,
      y: textY,
      width: textWidth,
      height: textHeight
    )
  }

  private func currentSafeAreaBottom() -> CGFloat {
    if let windowBottom = window?.safeAreaInsets.bottom {
      return windowBottom
    } else if let superviewBottom = superview?.safeAreaInsets.bottom {
      return superviewBottom
    }
    return self.safeAreaInsets.bottom
  }

  private func currentBottomInsetPadding() -> CGFloat {
    currentSafeAreaBottom()
  }

}

// MARK: - Keyboard handling

extension InputContainerView {
  
  @objc private func handleKeyboardWillChange(_ notification: Notification) {
    print("handleKeyboardWillChange")
    let candidate = isKeyboardVisibleFor(notification)
    if suppressKeyboardUntilMatch {
      // Ignore transitional event until it matches the frozen state
      if candidate != frozenKeyboardVisible {
        print("[Keyboard] suppressed mismatched willChange visible=\(candidate) frozen=\(frozenKeyboardVisible)")
        return
      } else {
        suppressKeyboardUntilMatch = false
        isOrientationChanging = false
      }
    }
    updateForKeyboard(visible: candidate, notification: notification)
  }

  private func isKeyboardVisibleFor(_ notification: Notification) -> Bool {
    guard
      let window = window,
      let endFrame = (notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
    else {
      return isKeyboardVisible
    }
 
    let inputHeightWithoutKeyboard = baseHeight + currentSafeAreaBottom()
    print("isVisble: \(endFrame.origin.y + inputHeightWithoutKeyboard < window.bounds.height),  isLandscape: \(traitCollection.verticalSizeClass == .compact) endFrame: \(endFrame)")
  
    return endFrame.origin.y + inputHeightWithoutKeyboard < window.bounds.height
  }

  private func updateForKeyboard(visible: Bool, notification: Notification) {
    isKeyboardVisible = visible
    let targetPadding = visible ? 0 : currentSafeAreaBottom()
    print("updateForKeyboard \(targetPadding)")
    animateBottomPadding(to: targetPadding, userInfo: notification.userInfo)
  }
  private func animateBottomPadding(to newPadding: CGFloat, userInfo: [AnyHashable: Any]?) {
    let oldPadding = currentBottomPadding
    let oldHeight = baseHeight + oldPadding
    currentBottomPadding = newPadding
    let newHeight = baseHeight + newPadding
    let delta = oldHeight - newHeight

    let duration = (userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? NSNumber)?.doubleValue ?? 0.25
    let curveRaw = (userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? NSNumber)?.intValue ?? UIView.AnimationCurve.easeInOut.rawValue
    let curve = UIView.AnimationCurve(rawValue: curveRaw) ?? .easeInOut

    UIView.performWithoutAnimation {
      self.invalidateIntrinsicContentSize()
      if abs(delta) > 0.5 {
        self.transform = CGAffineTransform(translationX: 0, y: -delta)
      }
      self.layoutIfNeeded()
    }

    let animator = UIViewPropertyAnimator(duration: duration, curve: curve) {
      self.transform = .identity
    }
    
    self.animator = animator
    animator.startAnimation()
  }
  
}

extension InputContainerView {
  
  // MARK: - Orientation handling (freeze visibility)
  
  @objc private func handleWillChangeStatusBarOrientation(_ notification: Notification) {
    isOrientationChanging = true
    frozenKeyboardVisible = isKeyboardVisible
    let safe = currentSafeAreaBottom()
    print("[Orientation] willChange — frozenVisible=\(frozenKeyboardVisible), safeBottom=\(safe)")
    suppressKeyboardUntilMatch = true
  }

  @objc private func handleDidChangeStatusBarOrientation(_ notification: Notification) {
    // Re-apply padding using frozen state to snap to correct position with new safe area
    let targetPadding = frozenKeyboardVisible ? 0 : currentSafeAreaBottom()
    print("[Orientation] didChange — frozenVisible=\(frozenKeyboardVisible), newSafeBottom=\(currentSafeAreaBottom())")
    animateBottomPadding(to: targetPadding, userInfo: notification.userInfo)
  }

  // Public API for the owning controller to signal orientation transitions (iOS 13+ replacement)
  func beginOrientationTransition() {
    isOrientationChanging = true
    frozenKeyboardVisible = isKeyboardVisible
    suppressKeyboardUntilMatch = true
    print("[Orientation] beginTransition — frozenVisible=\(frozenKeyboardVisible)")
  }

  func endOrientationTransition() {
    // Unfreeze and force-apply correct padding for hidden keyboard case
    print("[Orientation] endTransition requested")
    isOrientationChanging = false
    let apply = { [weak self] in
      guard let self = self else { return }
      let targetPadding = self.frozenKeyboardVisible ? 0 : self.currentSafeAreaBottom()
      self.animateBottomPadding(to: targetPadding, userInfo: nil)
    }
    // Defer to next runloop so safeAreaInsets are updated after rotation
    DispatchQueue.main.async(execute: apply)
  }
}
