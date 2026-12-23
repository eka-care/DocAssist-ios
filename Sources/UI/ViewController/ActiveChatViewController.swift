//
//  ActiveChatViewController.swift
//  DocAssist-ios
//
//  Created by Brunda  B on 18/06/25.
//

import UIKit
import SwiftUI
import SwiftData
import EkaMedicalRecordsUI
import EkaMedicalRecordsCore

public class ActiveChatViewController: UIViewController {
  
  private let backgroundColor: Color?
  private let patientSubtitle: String?
  private let oid: String
  private let userDocId: String
  private let userBId: String
  private let calledFromPatientContext: Bool
  private let authToken: String
  private let authRefreshToken: String
  var userMergedOids: [String]?
  
  var docAssistView: AnyView?
  var vm: ChatViewModel
  var suggestionsDelegae: GetMoreSuggestions?
  var getPatientDetailsDelegate: GetPatientDetails?
  var openType: String? = nil
    
  public init(
    backgroundColor: Color? = nil,
    patientSubtitle: String?,
    oid: String,
    userDocId: String,
    userBId: String,
    delegate: ConvertVoiceToText,
    calledFromPatientContext: Bool,
    authToken: String,
    authRefreshToken: String,
    deepThoughtNavigationDelegate: DeepThoughtsViewDelegate,
    suggestionsDelegate: GetMoreSuggestions? = nil,
    userMergedOids: [String]? = nil,
    getPatientDetailsDelegate: GetPatientDetails? = nil,
    openType: String? = nil,
    initialMessage: String? = nil
  ) {
    self.vm = ChatViewModel(
      delegate: delegate,
      deepThoughtNavigationDelegate: deepThoughtNavigationDelegate,
      userBid: userBId,
      userDocId: userDocId,
      patientName: patientSubtitle ?? "",
      suggestionsDelegate: suggestionsDelegate,
      getPatientDetailsDelegate: getPatientDetailsDelegate,
      openType: openType,
      initialMessage: initialMessage
    )
    self.backgroundColor = backgroundColor
    self.patientSubtitle = patientSubtitle
    self.oid = oid
    self.userDocId = userDocId
    self.userBId = userBId
    self.calledFromPatientContext = calledFromPatientContext
    self.authToken = authToken
    self.authRefreshToken = authRefreshToken
    self.userMergedOids = userMergedOids
    
    super.init(nibName: nil, bundle: nil)
 //   registerUISdk()
    registerCoreSdk(authToken: authToken, refreshToken: authRefreshToken, oid: oid, bid: userBId, userDocId: userDocId, userMergeOids: userMergedOids)
  }
  
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }
  
  public override func viewDidLoad() {
    super.viewDidLoad()
    
    setupSubViews()
    DocAssistEventManager.shared.trackEvent(event: .docAssistLandingPage, properties: nil)
  }
  
  private func setupSwiftUIView() async {
    let sessionPresent = await vm.isSessionsPresent(oid: oid, userDocId: userDocId, userBId: userBId)
    if calledFromPatientContext, sessionPresent {
        let existingChatsView = ExistingPatientChatsView(
            patientName: patientSubtitle ?? "",
            viewModel: vm,
            oid: oid,
            userDocId: userDocId,
            userBId: userBId,
            calledFromPatientContext: true,
            authToken: authToken,
            authRefreshToken: authRefreshToken
        )
        .navigationBarHidden(true)
      docAssistView = AnyView(existingChatsView.modelContainer(ChatStore.container))
    } else {
      let newSession = await vm.createSession(subTitle: patientSubtitle, oid: oid, userDocId: userDocId, userBId: userBId)
        let activeChatView = ActiveChatView(
            session: newSession,
            viewModel: vm,
            backgroundColor: backgroundColor,
            patientName: patientSubtitle ?? "",
            calledFromPatientContext: true,
            userDocId: userDocId,
            userBId: userBId,
            authToken: authToken,
            authRefreshToken: authRefreshToken
        )
        .navigationBarHidden(true)
      docAssistView = await AnyView(activeChatView.modelContainer(ChatStore.container))
      DocAssistEventManager.shared.trackEvent(event: .docAssistLandingPage, properties: nil)
    }
  }
  
  override public func viewWillAppear(_ animated: Bool) {
      super.viewWillAppear(animated)
      self.navigationController?.setNavigationBarHidden(true, animated: false)
  }
  
  private func setupSubViews() {
    Task {
      await setupSwiftUIView()
      
      DispatchQueue.main.async { [weak self] in
        guard let self else { return }
        let uiHostingViewController = UIHostingController(rootView: docAssistView)
        
        addChild(uiHostingViewController)
        view.addSubview(uiHostingViewController.view)
        
        uiHostingViewController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
          uiHostingViewController.view.topAnchor.constraint(equalTo: view.topAnchor),
          uiHostingViewController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
          uiHostingViewController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
          uiHostingViewController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
      }
    }
  }
}

extension ActiveChatViewController {
  func registerCoreSdk(authToken: String, refreshToken: String, oid: String, bid: String, userDocId: String, userMergeOids: [String]?) {
    MRInitializer.shared
      .registerCoreSdk(
        authToken: authToken,
        refreshToken: refreshToken,
        oid: oid,
        bid: bid,
        userMergedOids: userMergedOids
      )
  }
}
