import UIKit

final class MessagesCollectionViewController: UICollectionViewController, UICollectionViewDelegateFlowLayout {

  private let cellReuseIdentifier = "MessageCell"
  private let messages: [String] = (1...50).map { "message \($0)" }
  private lazy var inputBar: InputContainerView = {
    let view = InputContainerView()
    view.translatesAutoresizingMaskIntoConstraints = false
    view.actionButton.addTarget(self, action: #selector(didTapSend), for: .touchUpInside)
    return view
  }()

  init() {
    let layout = UICollectionViewFlowLayout()
    layout.scrollDirection = .vertical
    layout.minimumLineSpacing = 8
    layout.minimumInteritemSpacing = 8
    super.init(collectionViewLayout: layout)
  }

  required init?(coder: NSCoder) {
    super.init(coder: coder)
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    title = "Messages"
    collectionView.backgroundColor = .systemBackground
    collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: cellReuseIdentifier)
    collectionView.keyboardDismissMode = .interactive
    collectionView.alwaysBounceVertical = true
    if navigationController == nil {
      navigationItem.largeTitleDisplayMode = .always
    }
    configureKeyboardDismiss()
    // Attach input bar via inputAccessoryView (already returned in override)
  }

  override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
    super.viewWillTransition(to: size, with: coordinator)
    inputBar.beginOrientationTransition()
    coordinator.animate(alongsideTransition: { _ in
      // Force system to re-query accessory intrinsic size during rotation
      self.reloadInputViews()
    }, completion: { _ in
      self.inputBar.endOrientationTransition()
      // Ensure final layout reflects new safe area
      self.reloadInputViews()
      self.view.setNeedsLayout()
      self.view.layoutIfNeeded()
    })
  }

  // MARK: UICollectionViewDataSource

  override func numberOfSections(in collectionView: UICollectionView) -> Int {
    1
  }

  override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
    messages.count
  }

  override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
    let cell = collectionView.dequeueReusableCell(withReuseIdentifier: cellReuseIdentifier, for: indexPath)
    configure(cell: cell, with: messages[indexPath.item])
    return cell
  }

  // MARK: UICollectionViewDelegateFlowLayout

  func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
    let inset: CGFloat = 16
    let width = collectionView.bounds.width - inset * 2
    return CGSize(width: width, height: 44)
  }

  func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, insetForSectionAt section: Int) -> UIEdgeInsets {
    UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
  }

  // MARK: - Private

  private func configure(cell: UICollectionViewCell, with text: String) {
    cell.contentView.backgroundColor = .secondarySystemBackground
    cell.contentView.layer.cornerRadius = 8
    cell.contentView.layer.masksToBounds = true

    let tag = 1001
    let label: UILabel
    if let existing = cell.contentView.viewWithTag(tag) as? UILabel {
      label = existing
    } else {
      label = UILabel()
      label.tag = tag
      label.translatesAutoresizingMaskIntoConstraints = false
      label.font = .systemFont(ofSize: 16, weight: .regular)
      label.textColor = .label
      cell.contentView.addSubview(label)
      NSLayoutConstraint.activate([
        label.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor, constant: 12),
        label.trailingAnchor.constraint(lessThanOrEqualTo: cell.contentView.trailingAnchor, constant: -12),
        label.centerYAnchor.constraint(equalTo: cell.contentView.centerYAnchor)
      ])
    }
    label.text = text
  }

  override var inputAccessoryView: UIView? {
    inputBar
  }

  override var canBecomeFirstResponder: Bool {
    true
  }

  private func configureKeyboardDismiss() {
    let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
    tap.cancelsTouchesInView = false
    collectionView.addGestureRecognizer(tap)
  }

  @objc private func dismissKeyboard() {
    view.endEditing(true)
  }

  @objc private func didTapSend() {
    // Placeholder action
    inputBar.textField.text = nil
  }
}


