import SwiftUI
import WidgetKit

@main
struct BankingWidgetBundle: WidgetBundle {
    var body: some Widget {
        BankingWidget()
        BrokerageWidget()
        RetirementWidget()
        LoansWidget()
    }
}
