import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_error.dart';
import '../services/error_manager.dart';

/// Widget reutilizable para mostrar errores de manera consistente
class ErrorBanner extends StatelessWidget {
  /// ID de la pantalla (para errores screen-scoped)
  /// Si es null, mostrará el error global
  final String? screenId;

  /// Margen adicional alrededor del banner
  final EdgeInsetsGeometry? margin;

  const ErrorBanner({
    Key? key,
    this.screenId,
    this.margin,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ErrorManager>(
      builder: (context, errorManager, _) {
        // Obtener el error apropiado (screen-scoped o global)
        final error = screenId != null
            ? errorManager.getScreenError(screenId!)
            : errorManager.globalError;

        // Si no hay error, no mostrar nada
        if (error == null) {
          return const SizedBox.shrink();
        }

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          margin: margin ?? const EdgeInsets.only(bottom: 16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: error.getColor().withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: error.getColor(),
                width: 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icono
                Icon(
                  error.getIcon(),
                  color: error.getColor(),
                  size: 24,
                ),
                const SizedBox(width: 12),

                // Mensaje
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        error.message,
                        style: TextStyle(
                          color: error.getColor(),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      // Botón de acción (si existe)
                      if (error.action != null && error.actionLabel != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: TextButton(
                            onPressed: error.action,
                            style: TextButton.styleFrom(
                              foregroundColor: error.getColor(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              error.actionLabel!,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Botón cerrar
                IconButton(
                  icon: Icon(
                    Icons.close,
                    color: error.getColor(),
                    size: 20,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    if (screenId != null) {
                      errorManager.clearError(screenId: screenId);
                    } else {
                      errorManager.clearError();
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Widget compacto para mostrar errores en línea (para validaciones)
class InlineErrorMessage extends StatelessWidget {
  final String message;
  final EdgeInsetsGeometry? padding;

  const InlineErrorMessage({
    Key? key,
    required this.message,
    this.padding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            size: 16,
            color: Colors.red.shade700,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12,
                color: Colors.red.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
