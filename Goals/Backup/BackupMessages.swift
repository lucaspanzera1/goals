import Backup
import Foundation

extension BackupError {
    /// The problem without a subject, for stored data ("Problema encontrado: …").
    var detail: String {
        switch self {
        case .notReadable: "conteúdo ilegível"
        case .wrongFormat: "formato desconhecido"
        case .unsupportedVersion(let v): "formato mais novo (\(v)) do que esta versão do app entende"
        case .invalidDay(let day): "uma data inválida (\(day))"
        case .invalidValue(let field): "um valor inválido em \(field)"
        case .duplicateID: "itens repetidos"
        case .duplicateDayPlan(let day): "dois planos para o dia \(day)"
        case .unknownCategory: "uma categoria que não existe"
        }
    }

    /// Shown when an import is refused. Nothing was changed.
    var message: String {
        switch self {
        case .notReadable: "O arquivo não pôde ser lido como backup."
        case .wrongFormat: "Este arquivo não é um backup do Goals."
        case .unsupportedVersion(let v): "Este backup usa um formato mais novo (\(v)) do que esta versão do app entende."
        case .invalidDay(let day): "O backup tem uma data inválida: \(day)."
        case .invalidValue(let field): "O backup tem um valor inválido em \(field)."
        case .duplicateID: "O backup tem itens repetidos."
        case .duplicateDayPlan(let day): "O backup tem dois planos para o dia \(day)."
        case .unknownCategory: "O backup cita uma categoria que não está nele."
        }
    }
}

extension PendingImport {
    var confirmationMessage: String {
        let date = exportedAt.formatted(date: .abbreviated, time: .shortened)
        return "Backup de \(date): \(goalCount) metas, \(missionCount) missões e \(logCount) registros. "
            + "Todos os dados atuais serão substituídos."
    }
}
