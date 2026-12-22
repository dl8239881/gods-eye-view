import CarPlay
import Foundation
import UIKit

@objc(CarPlaySceneDelegate)
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    var interfaceController: CPInterfaceController?

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene, didConnect interfaceController: CPInterfaceController) {
        self.interfaceController = interfaceController
        interfaceController.setRootTemplate(rootTemplate(), animated: true, completion: nil)
    }

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene, didDisconnectInterfaceController interfaceController: CPInterfaceController) {
        self.interfaceController = nil
    }

    private func onMain<T>(_ work: () -> T) -> T {
        if Thread.isMainThread { return work() }
        return DispatchQueue.main.sync(execute: work)
    }

    private func rootTemplate() -> CPListTemplate {
        onMain {
            self.buildRootTemplate()
        }
    }

    private func buildRootTemplate() -> CPListTemplate {
        let bank = BankStore.shared
        let market = MarketStore.shared
        let balances = CPListItem(text: "Account balances", detailText: balanceLine(bank))
        balances.handler = { [weak self] _, completion in
            self?.interfaceController?.pushTemplate(self?.balancesTemplate() ?? CPInformationTemplate(title: "Balances", layout: .leading, items: [], actions: []), animated: true, completion: nil)
            completion()
        }

        let portfolioValue = market.portfolioValueAUD()
        let portfolio = CPListItem(text: "Portfolio", detailText: SCBFormat.money(portfolioValue))
        portfolio.handler = { [weak self] _, completion in
            self?.interfaceController?.pushTemplate(self?.portfolioTemplate() ?? CPInformationTemplate(title: "Portfolio", layout: .leading, items: [], actions: []), animated: true, completion: nil)
            completion()
        }

        let recent = CPListItem(text: "Recent transactions", detailText: bank.transactions.first?.merchant ?? "None")
        recent.handler = { [weak self] _, completion in
            self?.interfaceController?.pushTemplate(self?.transactionsTemplate() ?? CPListTemplate(title: "Recent", sections: []), animated: true, completion: nil)
            completion()
        }

        let nearby = CPListItem(text: "Nearby branches & ATMs", detailText: "Geraldton · Perth")
        nearby.handler = { [weak self] _, completion in
            self?.interfaceController?.pushTemplate(self?.branchesTemplate() ?? CPListTemplate(title: "Branches", sections: []), animated: true, completion: nil)
            completion()
        }

        let section = CPListSection(items: [balances, portfolio, recent, nearby])
        return CPListTemplate(title: "Southern Cross", sections: [section])
    }

    private func balanceLine(_ bank: BankStore) -> String {
        "Everyday \(SCBFormat.money(bank.everyday.balance))"
    }

    private func balancesTemplate() -> CPInformationTemplate {
        onMain { self.buildBalancesTemplate() }
    }

    private func buildBalancesTemplate() -> CPInformationTemplate {
        let bank = BankStore.shared
        let items = bank.accounts.map {
            CPInformationItem(title: $0.name, detail: SCBFormat.money($0.balance))
        }
        return CPInformationTemplate(title: "Balances", layout: .leading, items: items, actions: [])
    }

    private func portfolioTemplate() -> CPInformationTemplate {
        onMain { self.buildPortfolioTemplate() }
    }

    private func buildPortfolioTemplate() -> CPInformationTemplate {
        let market = MarketStore.shared
        let bank = BankStore.shared
        var items = [
            CPInformationItem(title: "Portfolio value", detail: SCBFormat.money(market.portfolioValueAUD())),
            CPInformationItem(title: "Holdings", detail: "\(bank.holdings.count)")
        ]
        for holding in bank.holdings.prefix(4) {
            let quote = market.quotes[holding.symbol]
            let value = (quote.map { market.audPrice(for: $0) } ?? holding.averageCostAUD) * holding.quantity
            items.append(CPInformationItem(title: holding.symbol, detail: SCBFormat.money(value)))
        }
        return CPInformationTemplate(title: "Portfolio", layout: .leading, items: items, actions: [])
    }

    private func transactionsTemplate() -> CPListTemplate {
        onMain { self.buildTransactionsTemplate() }
    }

    private func buildTransactionsTemplate() -> CPListTemplate {
        let items = BankStore.shared.transactions.prefix(8).map { entry in
            CPListItem(text: entry.merchant, detailText: SCBFormat.money(entry.amount))
        }
        return CPListTemplate(title: "Recent", sections: [CPListSection(items: Array(items))])
    }

    private func branchesTemplate() -> CPListTemplate {
        let items = SeedData.geraldtonBranches.map { branch in
            CPListItem(text: branch.name, detailText: "\(branch.kind) · \(branch.suburb)")
        }
        return CPListTemplate(title: "Branches", sections: [CPListSection(items: items)])
    }
}
